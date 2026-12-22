import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../core/app_config.dart';
import '../models/member_model.dart';
import '../models/menu_model.dart';

class LiveApiException implements Exception {
  final String code;
  const LiveApiException(this.code);
  bool get sessionInvalid => const {
    'INVALID_SESSION', 'SESSION_EXPIRED', 'DEVICE_MISMATCH',
    'MEMBER_INACTIVE', 'UNAUTHORIZED',
  }.contains(code);
}

class LiveApiService {
  // Pending revocations are isolated from the current login session.
  static final _pending = <String, Map<String, dynamic>>{};
  static final _running = <String, Future<bool>>{};
  static final logoutStatus = ValueNotifier<String>('');

  static void _updateLogoutStatus() {
    logoutStatus.value = _pending.isEmpty ? '' : _running.isNotEmpty
        ? 'Pencabutan sesi server sedang diproses.'
        : 'Pencabutan sesi server belum terkonfirmasi. Coba lagi saat terhubung.';
  }

  static Future<bool> _revoke(String token) {
    final running = _running[token];
    if (running != null) return running;
    final session = _pending[token];
    if (session == null) return Future.value(true);
    final task = _revokeWithRetry(token, session);
    _running[token] = task;
    _updateLogoutStatus();
    return task;
  }

  static Future<bool> _revokeWithRetry(String token, Map<String, dynamic> session) async {
    try {
      for (var attempt = 0; attempt < 3; attempt++) {
        if (attempt > 0) await Future<void>.delayed(Duration(seconds: attempt * 2));
        try {
          await _call('logout', session);
          _pending.remove(token);
          return true;
        } on LiveApiException catch (error) {
          if (error.code == 'INVALID_SESSION') {
            _pending.remove(token);
            return true;
          }
        } catch (_) {
          // Network/server failure: retry the same old session only.
        }
      }
      return false;
    } finally {
      _running.remove(token);
      _updateLogoutStatus();
    }
  }

  static void retryPendingLogout() {
    for (final token in _pending.keys.toList()) {
      unawaited(_revoke(token));
    }
  }

  static String? _token;
  static String? _device;
  static List<MenuModel> menus = [];
  static List<String> announcements = [];
  static String _newDevice() => List.generate(24, (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2,'0')).join();
  static Future<Map<String,dynamic>> _call(String action, Map<String,dynamic> payload) async {
    final total = Stopwatch()..start();
    var phase = Stopwatch()..start();
    String outcome = 'FAILED';
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      return await (() async {
        final req = await client.postUrl(Uri.parse(AppConfig.apiBaseUrl));
        req.followRedirects = false;
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode({
          if (action == 'login_dashboard' || action == 'savings_history' || action == 'shopping_history' || action == 'sembako_sso' || action.startsWith('tepoki_') || action.startsWith('complaint_') || action.startsWith('rat_') || action == 'member_card' || action == 'member_card_photo') 'apiVersion': AppConfig.apiVersion,
          'action': action,
          'payload': payload,
        }));
        var res = await req.close();
        if (kDebugMode) debugPrint('[KM PERF] $action POST headers: ${phase.elapsedMilliseconds} ms');
        phase = Stopwatch()..start();
        if (res.statusCode == 302 || res.statusCode == 303) {
          final location = res.headers.value('location');
          if (location == null) throw StateError('Redirect API tidak valid.');
          final uri = Uri.parse(location);
          if (uri.scheme != 'https' || uri.host != 'script.googleusercontent.com') throw StateError('Redirect API ditolak.');
          await res.drain<void>();
          final next = await client.getUrl(uri);
          next.followRedirects = false;
          res = await next.close();
          if (kDebugMode) debugPrint('[KM PERF] $action redirect GET headers: ${phase.elapsedMilliseconds} ms');
          phase = Stopwatch()..start();
        }
        if (res.statusCode != 200) throw StateError('HTTP ${res.statusCode}');
        final result = jsonDecode(await res.transform(utf8.decoder).join());
        if (result is! Map<String,dynamic>) throw StateError('Respons API tidak valid.');
        if (result['ok'] != true) {
          if (action == 'dashboard' || action == 'logout' || action == 'savings_history' || action == 'shopping_history' || action == 'sembako_sso' || action.startsWith('tepoki_') || action.startsWith('complaint_') || action.startsWith('rat_') || action == 'member_card' || action == 'member_card_photo') throw LiveApiException('${result['code'] ?? 'API_ERROR'}');
          throw StateError('${result['message'] ?? result['code'] ?? 'API gagal'}');
        }
        if (kDebugMode) {
          debugPrint('[KM PERF] $action body/decode: ${phase.elapsedMilliseconds} ms');
          final meta = result['meta'];
          if (meta is Map && meta['processingMs'] is num) {
            debugPrint('[KM PERF] $action server processing: ${meta['processingMs']} ms');
          }
        }
        outcome = 'OK';
        return result;
      })().timeout(const Duration(seconds: 60));
    } finally {
      client.close(force:true);
      if (kDebugMode) debugPrint('[KM PERF] $action TOTAL: ${total.elapsedMilliseconds} ms | $outcome');
    }
  }
  static Map<String,dynamic> get _session => {'token':_token,'deviceId':_device,'appVersion':AppConfig.appVersion};
  static Future<MemberModel?> login(String username,String pin) async {
    unawaited(logout());
    retryPendingLogout();
    _device = _newDevice();
    try {
      final result = await _call('login_dashboard', {
        'username': username.trim(),
        'pin': pin,
        'deviceId': _device,
        'deviceName': 'KOPINA iOS',
        'appVersion': AppConfig.appVersion,
      });
      final token = result['token'];
      if (token is! String || !RegExp(r'^[a-fA-F0-9]{96}$').hasMatch(token)) throw StateError('Token tidak valid.');
      _token = token;
      if (result['code'] != 'LOGIN_DASHBOARD_SUCCESS') {
        throw StateError('Respons login tidak valid.');
      }
      final profile = result['profile'];
      final data = result['data'];
      if (profile is! Map || data is! Map || data['profile'] is! Map ||
          profile['idAnggota'] is! String ||
          profile['idAnggota'] != data['profile']['idAnggota']) {
        throw StateError('Identitas dashboard tidak sesuai.');
      }
      return _parseDashboard(result);
    } catch (_) { unawaited(logout()); rethrow; }
  }
  static Future<Uri> sembakoLoginUrl() async {
    final token = _token;
    final identity = _sessionIdentity;
    if (token == null) throw const LiveApiException('INVALID_SESSION');
    final result = await _call('sembako_sso', _session);
    if (_token != token || !identical(identity, _sessionIdentity)) {
      throw const LiveApiException('INVALID_SESSION');
    }
    final raw = result['url'];
    if (result['code'] != 'SEMBAKO_SSO_SUCCESS' || raw is! String) {
      throw StateError('Respons SSO tidak valid.');
    }
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' ||
        uri.host != 'script.google.com' || uri.userInfo.isNotEmpty ||
        uri.port != 443 || uri.hasFragment ||
        uri.path != '/macros/s/AKfycbzBFe65sdKde_xG0ijYV1EhMVIvxWYU6J31zRApmsCAJHRakPZKqctq7tT51ic9BJfZRA/exec' ||
        uri.queryParametersAll.length != 1 ||
        uri.queryParametersAll['token']?.length != 1 ||
        !RegExp(r'^[A-Za-z0-9_-]+={0,2}$').hasMatch(uri.queryParameters['token'] ?? '')) {
      throw StateError('URL SSO tidak valid.');
    }
    return uri;
  }

  static Future<Map<String, dynamic>> complaint(String action, Map<String, dynamic> fields) async {
    final identity = sessionIdentity;
    if (_token == null) throw const LiveApiException('INVALID_SESSION');
    if (!const ['categories','list','detail','create','reply'].contains(action)) {
      throw ArgumentError('Action tidak valid');
    }
    final r = await _call('complaint_$action', {...fields, ..._session});
    if (!identical(identity, sessionIdentity)) throw const LiveApiException('INVALID_SESSION');
    if (r['code'] != 'COMPLAINT_SUCCESS') throw StateError('Respons tidak valid');
    return Map<String, dynamic>.from(r['data'] as Map);
  }

  static Future<Map<String, dynamic>> rat(String action, Map<String, dynamic> fields) async {
    final identity = sessionIdentity;
    if (_token == null) throw const LiveApiException('INVALID_SESSION');
    if (!const ['list','detail','documents','decisions','proposals','rsvp','proposal_create'].contains(action)) {
      throw ArgumentError('Action RAT tidak valid');
    }
    final r = await _call('rat_$action', {...fields, ..._session});
    if (!identical(identity, sessionIdentity)) throw const LiveApiException('INVALID_SESSION');
    if (r['code'] != 'RAT_SUCCESS') throw StateError('Respons RAT tidak valid');
    return Map<String, dynamic>.from(r['data'] as Map);
  }

  // Kartu anggota memakai sesi yang sama, tidak menyimpan token tambahan.
  static Future<Map<String, dynamic>> memberCard() =>
      _memberCardRequest('member_card', 'MEMBER_CARD_SUCCESS');

  static Future<Map<String, dynamic>> memberCardPhoto() =>
      _memberCardRequest('member_card_photo', 'MEMBER_CARD_PHOTO_SUCCESS');

  static Future<Map<String, dynamic>> _memberCardRequest(
      String action, String expectedCode) async {
    final identity = sessionIdentity;
    final token = _token;
    if (token == null || _device == null) {
      throw const LiveApiException('INVALID_SESSION');
    }
    final response = await _call(action, _session);
    if (_token != token || !identical(identity, sessionIdentity)) {
      throw const LiveApiException('INVALID_SESSION');
    }
    if (response['code'] != expectedCode || response['data'] is! Map) {
      throw StateError('Respons kartu anggota tidak valid.');
    }
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  static Future<MemberModel> dashboard() async {
    if (_token == null) throw const LiveApiException('INVALID_SESSION');
    final tokenAtStart = _token;
    final r = await _call('dashboard',_session);
    if (_token != tokenAtStart) throw const LiveApiException('INVALID_SESSION');
    return _parseDashboard(r);
  }

  static Future<Map<String, dynamic>> savingsHistory({
    required int year, required int month, required String type,
    required int page,
  }) async {
    final token = _token;
    if (token == null) throw const LiveApiException('INVALID_SESSION');
    final r = await _call('savings_history', {
      ..._session, 'tahunBuku': year, 'bulan': month,
      'jenis': type, 'page': page, 'pageSize': 20,
    });
    if (_token != token) throw const LiveApiException('INVALID_SESSION');
    if (r['code'] != 'SAVINGS_HISTORY_SUCCESS') {
      throw StateError('Respons riwayat tidak valid.');
    }
    return Map<String, dynamic>.from(r['data'] as Map);
  }

  static Future<Map<String, dynamic>> shoppingHistory({
    required int year, required int month, required String buyer,
    required String source, required int page,
  }) async {
    final token = _token;
    if (token == null) throw const LiveApiException('INVALID_SESSION');
    final r = await _call('shopping_history', {
      ..._session, 'tahunBuku': year, 'bulan': month,
      'jenisPembeli': buyer, 'sumber': source, 'page': page, 'pageSize': 20,
    });
    if (_token != token) throw const LiveApiException('INVALID_SESSION');
    if (r['code'] != 'SHOPPING_HISTORY_SUCCESS') {
      throw StateError('Respons belanja tidak valid.');
    }
    return Map<String, dynamic>.from(r['data'] as Map);
  }

  static final _tepokiCache = <String, Map<String, dynamic>>{};
  static final _tepokiTime = <String, DateTime>{};
  static final _tepokiPending = <String, Future<Map<String, dynamic>>>{};
  static Object _sessionIdentity = Object();
  static Object get sessionIdentity => _sessionIdentity;

  static Future<Map<String, dynamic>> tepoki(String mode, {bool force = false}) async {
    final token = _token;
    if (token == null) throw const LiveApiException('INVALID_SESSION');
    if (!const ['summary', 'financing', 'funding'].contains(mode)) {
      throw ArgumentError('Mode TEPOKI tidak valid');
    }
    final pending = _tepokiPending[mode];
    if (pending != null) return pending;
    final cached = _tepokiCache[mode];
    final time = _tepokiTime[mode];
    if (!force && cached != null && time != null &&
    DateTime.now().difference(time).inSeconds < AppConfig.cacheSeconds) {
  return cached;
}
    final task = _fetchTepoki(mode, token);
    _tepokiPending[mode] = task;
    try { return await task; }
    finally { if (identical(_tepokiPending[mode], task)) _tepokiPending.remove(mode); }
  }

  static Future<Map<String, dynamic>> _fetchTepoki(String mode, String token) async {
    final r = await _call('tepoki_$mode', _session);
    if (_token != token) throw const LiveApiException('INVALID_SESSION');
    if (r['code'] != 'TEPOKI_${mode.toUpperCase()}_SUCCESS' || r['data'] is! Map) {
      throw StateError('Respons TEPOKI tidak valid');
    }
    final data = Map<String, dynamic>.from(r['data'] as Map);
    _tepokiCache[mode] = data;
    _tepokiTime[mode] = DateTime.now();
    return data;
  }

  static MemberModel _parseDashboard(Map<String,dynamic> r) {
    final d = Map<String,dynamic>.from(r['data'] as Map);
    final p = Map<String,dynamic>.from(d['profile'] as Map);
    final s = Map<String,dynamic>.from(d['savings'] as Map);
    final h = Map<String,dynamic>.from(d['shu'] as Map);
    double money(Map<String,dynamic> m,String k) {
      final v=m[k]; if(v is! num || !v.isFinite) throw StateError('Data $k belum tersedia.'); return v.toDouble();
    }
    if(s['available']!=true || h['available']!=true || h['konsisten']!=true) throw StateError('Saldo atau SHU belum tersedia atau belum konsisten.');
    final nextMenus = (d['menus'] as List).map((x)=>MenuModel(menuId:x['menuId'] as String,menuName:x['menuName'] as String,description:x['description'] as String,icon:x['icon'] as String,menuType:x['menuType'] as String,target:x['target'] as String,sortOrder:(x['sortOrder'] as num).toInt(),isActive:true)).toList();
    final nextAnnouncements = (d['announcements'] as List).map((x)=>'${x['title']}\n${x['content'] ?? ''}').toList();
    final member = MemberModel(idAnggota:p['idAnggota'] as String,noAnggota:p['noAnggota'] as String,nama:p['nama'] as String,unitKerja:'${p['unitKerja'] ?? ''}',status:'${p['status'] ?? ''}',tahunBuku:int.parse('${d['tahunBuku']}'),simpananPokok:s['simpananPokok']==null?null:money(s,'simpananPokok'),simpananWajib:money(s,'simpananWajib'),simpananSukarela:money(s,'simpananSukarela'),totalBelanja:money(s,'totalBelanja'),shuWajib:money(h,'shuWajib'),shuSukarela:money(h,'shuSukarela'),shuJasa:money(h,'shuJasa'), updatedAt: DateTime.tryParse('${d['updatedAt'] ?? ''}') ?? DateTime.now());
    menus = nextMenus;
    announcements = nextAnnouncements;
    return member;
  }
  static Future<bool> logout() {
    final token = _token;
    final session = _session;
    _sessionIdentity = Object();
    _tepokiCache.clear();
    _tepokiTime.clear();
    _tepokiPending.clear();
    _token = null;
    _device = null;
    menus = [];
    announcements = [];
    if (token == null) return Future.value(true);
    _pending[token] = session;
    return _revoke(token);
  }
}

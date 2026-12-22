import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_config.dart';
import '../core/member_card_logo.dart';
import '../models/member_card_model.dart';
import '../models/member_model.dart';
import '../services/live_api_service.dart';

/// Embedded in the existing bottom navigation "Kartu"; no nested scaffold.
class MemberCardScreen extends StatefulWidget {
  final MemberModel member;
  final bool active;
  final VoidCallback? onSessionInvalid;

  const MemberCardScreen({
    super.key,
    required this.member,
    this.active = true,
    this.onSessionInvalid,
  });

  @override
  State<MemberCardScreen> createState() => _MemberCardScreenState();
}

class _MemberCardScreenState extends State<MemberCardScreen>
    with WidgetsBindingObserver {
  static const _green = Color(0xFF103D2B);
  static const _darkGreen = Color(0xFF082B20);
  static const _gold = Color(0xFFDDB45C);
  static const _ink = Color(0xFF193B2C);
  static const _muted = Color(0xFF50675B);

  MemberCardData? _card;
  ImageProvider<Object>? _photo;
  String _photoStatus = 'MISSING';
  String? _error;
  bool _loading = false;
  bool _foreground = true;
  int _generation = 0;
  Timer? _expiryTimer;
  Object? _loadedIdentity;

  bool get _visible => mounted && widget.active && _foreground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    if (widget.active && _foreground) _scheduleLoad();
  }

  @override
  void didUpdateWidget(covariant MemberCardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active ||
        oldWidget.member.idAnggota != widget.member.idAnggota) {
      _clear();
      if (_visible) _scheduleLoad();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final next = state == AppLifecycleState.resumed;
    if (_foreground == next) return;
    _foreground = next;
    if (!mounted) return;
    setState(_clear);
    if (_visible) _scheduleLoad();
  }

  void _scheduleLoad() {
    final request = _generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_visible && request == _generation && !_loading) {
        unawaited(_load());
      }
    });
  }

  void _dropPhoto() {
    final old = _photo;
    _photo = null;
    if (old != null) {
      unawaited(old.evict().then<void>((_) {}, onError: (Object _) {}));
    }
  }

  void _clear() {
    _generation++;
    _expiryTimer?.cancel();
    _expiryTimer = null;
    _dropPhoto();
    _card = null;
    _loadedIdentity = null;
    _error = null;
    _photoStatus = 'MISSING';
    _loading = false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clear();
    super.dispose();
  }

  bool _current(int request, Object identity) =>
      _visible && request == _generation &&
      identical(identity, LiveApiService.sessionIdentity);

  void _expireSession() {
    if (!mounted) return;
    setState(_clear);
    final close = widget.onSessionInvalid;
    if (close != null) {
      close();
    } else {
      unawaited(LiveApiService.logout().then<void>((_) {}));
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  String _message(Object e) {
    if (e is LiveApiException) {
      switch (e.code) {
        case 'CARD_DISABLED':
          return 'Kartu digital belum tersedia. Hubungi pengurus KOPINA.';
        case 'CARD_UNAVAILABLE':
          return 'Layanan kartu sedang tidak tersedia. Coba kembali.';
        case 'SERVER_BUSY':
          return 'Server sedang sibuk. Silakan coba kembali.';
        case 'UPDATE_REQUIRED':
          return 'Silakan perbarui aplikasi KOPINA Mobile.';
        case 'MAINTENANCE':
          return 'Sistem sedang dalam pemeliharaan.';
        case 'FORBIDDEN':
          return 'Kartu anggota tidak dapat diakses.';
      }
    }
    return 'Kartu belum dapat dimuat. Periksa koneksi lalu coba kembali.';
  }

  Future<void> _load() async {
    if (!_visible || _loading) return;
    setState(() {
      _clear();
      _loading = true;
    });
    final request = _generation;
    final identity = LiveApiService.sessionIdentity;
    final expectedId = widget.member.idAnggota;

    try {
      final response = await LiveApiService.memberCard();
      if (!_current(request, identity)) return;
      final card = MemberCardData.fromApi(
        response,
        expectedMemberId: expectedId,
        apiUrl: AppConfig.apiBaseUrl,
      );
      setState(() {
        _card = card;
        _loadedIdentity = identity;
        _photoStatus = card.photoAvailable ? 'LOADING' : 'MISSING';
      });

      final remaining = card.qrExpiresAt.difference(DateTime.now().toUtc());
      if (remaining > Duration.zero) {
        _expiryTimer = Timer(remaining, () {
          if (_current(request, identity)) setState(() {});
        });
      }

      // Load only the authenticated member's photo, after the card is ready.
      if (card.photoAvailable) {
        try {
          final response = await LiveApiService.memberCardPhoto();
          if (!_current(request, identity)) return;
          final image = MemberCardPhoto.fromApi(response);
          setState(() {
            _photoStatus = image.status;
            if (image.bytes != null) {
              _photo = ResizeImage.resizeIfNeeded(
                400, null, MemoryImage(image.bytes!),
              );
            }
          });
        } on LiveApiException catch (e) {
          if (!_current(request, identity)) return;
          if (e.sessionInvalid) {
            _expireSession();
            return;
          }
          setState(() => _photoStatus = 'UNAVAILABLE');
        } catch (_) {
          if (_current(request, identity)) {
            setState(() => _photoStatus = 'UNAVAILABLE');
          }
        }
      }
    } on LiveApiException catch (e) {
      if (!_current(request, identity)) return;
      if (e.sessionInvalid) {
        _expireSession();
        return;
      }
      setState(() => _error = _message(e));
    } catch (_) {
      if (_current(request, identity)) {
        setState(() => _error = 'Kartu belum dapat dimuat. Periksa koneksi atau coba kembali.');
      }
    } finally {
      if (_current(request, identity)) {
        setState(() => _loading = false);
      }
    }
  }

  static String _display(String value) => value.isEmpty ? '—' : value;

  static String _joinDate(String value) {
    if (value.isEmpty) return '—';
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    // The join date is a calendar date, not an instant.
    final d = value.length == 10 ? date : date.toUtc().add(const Duration(hours: 7));
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
  }

  static String _wib(DateTime date) {
    final d = date.toUtc().add(const Duration(hours: 7));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} '
        '${two(d.hour)}:${two(d.minute)} WIB';
  }

  Widget _photoFrame() {
    final photo = _photo;
    return Container(
      width: 100,
      height: 124,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _gold,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: ColoredBox(
          color: const Color(0xFFECECDD),
          child: photo != null
              ? Image(
                  image: photo,
                  fit: BoxFit.cover,
                  semanticLabel: 'Foto anggota',
                  errorBuilder: (_, _, _) => const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.person_outline, size: 37, color: _green),
                        Text('Foto tidak terbaca', textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10, color: _green)),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: _photoStatus == 'LOADING'
                      ? const SizedBox(
                          width: 26, height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: _green,
                          ),
                        )
                      : const Icon(Icons.person_outline, size: 51, color: _green),
                ),
        ),
      ),
    );
  }

  Widget _field(String label, String value, {double size = 15}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(
          color: Color(0xFFE2C886), fontSize: 11, fontWeight: FontWeight.w600,
        )),
        const SizedBox(height: 4),
        Text(_display(value), style: TextStyle(
          color: Colors.white, fontSize: size, fontWeight: FontWeight.w600,
          height: 1.22,
        )),
      ],
    );
  }

  Widget _cardFace(MemberCardData card) {
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field('NAMA ANGGOTA', card.nama, size: 20),
        const SizedBox(height: 13),
        _field('NOMOR ANGGOTA', card.noAnggota, size: 18),
      ],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_green, _darkGreen],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFB98A32), width: 1.3),
        boxShadow: const [
          BoxShadow(color: Color(0x22103D2B), blurRadius: 18, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58, height: 64,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF8EF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Image.memory(kopinaMemberCardLogo, fit: BoxFit.contain,
                    semanticLabel: 'Logo resmi KOPINA'),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('KOPINA', style: TextStyle(
                      color: _gold, fontSize: 25, letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                    )),
                    SizedBox(height: 2),
                    Text('KARTU ANGGOTA DIGITAL', style: TextStyle(
                      color: Colors.white, fontSize: 10, letterSpacing: .65,
                      fontWeight: FontWeight.w600,
                    )),
                  ],
                ),
              ),
            ],
          ),
          const Divider(color: Color(0x669E844F), height: 34),
          LayoutBuilder(builder: (context, constraints) {
            if (constraints.maxWidth < 260 ||
                MediaQuery.textScalerOf(context).scale(14) > 19) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_photoFrame(), const SizedBox(height: 14), fields],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [_photoFrame(), const SizedBox(width: 15), Expanded(child: fields)],
            );
          }),
          const SizedBox(height: 17),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 11),
              decoration: BoxDecoration(
                color: const Color(0xFFE1F1D9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_user_outlined, color: _green, size: 16),
                  SizedBox(width: 6),
                  Text('ANGGOTA AKTIF', style: TextStyle(
                    fontSize: 12, color: _green, fontWeight: FontWeight.w800,
                  )),
                ],
              ),
            ),
          ]),
          const Divider(color: Color(0x669E844F), height: 30),
          _field('UNIT KERJA', card.unitKerja),
          if (card.jabatan.isNotEmpty) ...[
            const SizedBox(height: 12),
            _field('JABATAN', card.jabatan),
          ],
          const SizedBox(height: 12),
          _field('ANGGOTA SEJAK', _joinDate(card.tanggalMasuk)),
          const SizedBox(height: 5),
        ],
      ),
    );
  }

  Widget _qrPanel(MemberCardData card) {
    final expired = card.qrExpired;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDEE5DC)),
      ),
      child: Column(
        children: [
          const Text('Verifikasi keanggotaan', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink)),
          const SizedBox(height: 5),
          if (expired) ...[
            const SizedBox(height: 18),
            const Icon(Icons.qr_code_2, size: 54, color: _muted),
            const SizedBox(height: 10),
            const Text('QR kedaluwarsa. Perbarui kartu untuk memperoleh QR baru.',
              textAlign: TextAlign.center),
          ] else ...[
            const Text('Pindai dengan kamera perangkat lain.',
                textAlign: TextAlign.center, style: TextStyle(color: _muted)),
            const SizedBox(height: 8),
            LayoutBuilder(builder: (_, constraints) {
              final side = constraints.maxWidth.clamp(0.0, 282.0).toDouble();
              return QrImageView(
                data: card.verificationUrl.toString(),
                version: QrVersions.auto,
                size: side,
                padding: const EdgeInsets.all(18),
                backgroundColor: Colors.white,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
                semanticsLabel: 'QR verifikasi keanggotaan KOPINA',
                errorStateBuilder: (context, error) => const Center(
                  child: Text('QR tidak dapat ditampilkan. Perbarui kartu.',
                    textAlign: TextAlign.center),
                ),
              );
            }),
            Text('Berlaku hingga ${_wib(card.qrExpiresAt)}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 12)),
          ],
          const SizedBox(height: 14),
          const Text('QR hanya untuk verifikasi keanggotaan, bukan otorisasi transaksi.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
        ],
      ),
    );
  }

  String? get _photoNotice {
    switch (_photoStatus) {
      case 'MISSING':
        return 'Foto belum tercatat. Hubungi pengurus KOPINA.';
      case 'TOO_LARGE':
        return 'Foto melebihi batas ukuran 1 MiB. Hubungi pengurus KOPINA.';
      case 'UNSUPPORTED':
        return 'Format foto belum didukung. Hubungi pengurus KOPINA.';
      case 'UNAVAILABLE':
        return 'Foto belum dapat dimuat. Perbarui kartu untuk mencoba kembali.';
      default:
        return null;
    }
  }

  Widget _refreshButton({required String label}) => OutlinedButton.icon(
    onPressed: _loading ? null : () => unawaited(_load()),
    icon: _loading
        ? const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2))
        : const Icon(Icons.refresh),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      foregroundColor: _green,
      side: const BorderSide(color: _green),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!widget.active || !_foreground) return const SizedBox.shrink();
    final card = identical(_loadedIdentity, LiveApiService.sessionIdentity) ? _card : null;
    final notice = _photoNotice;
    return RefreshIndicator(
      onRefresh: _load,
      color: _green,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Kartu Anggota',
                      style: TextStyle(fontSize: 23, color: _ink, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    if (card == null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                        decoration: BoxDecoration(color: Colors.white,
                          borderRadius: BorderRadius.circular(18)),
                        child: Column(
                          children: [
                            if (_loading || _error == null) ...[
                              const CircularProgressIndicator(color: _green),
                              const SizedBox(height: 14),
                              const Text('Memuat kartu anggota…'),
                            ] else ...[
                              const Icon(Icons.badge_outlined, size: 42, color: _muted),
                              const SizedBox(height: 10),
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              _refreshButton(label: 'Coba lagi'),
                            ],
                          ],
                        ),
                      ),
                    ] else ...[
                      _cardFace(card),
                      if (notice != null) Padding(
                        padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                        child: Text(notice, textAlign: TextAlign.center,
                          style: const TextStyle(color: _muted, fontSize: 12)),
                      ),
                      const SizedBox(height: 18),
                      _qrPanel(card),
                      const SizedBox(height: 15),
                      _refreshButton(label: card.qrExpired ? 'Perbarui QR' : 'Perbarui kartu'),
                      const SizedBox(height: 9),
                      Text('Data server: ${_wib(card.issuedAt)}', textAlign: TextAlign.center,
                        style: const TextStyle(color: _muted, fontSize: 12)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

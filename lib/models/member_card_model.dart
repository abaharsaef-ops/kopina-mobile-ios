import 'dart:convert';
import 'dart:typed_data';

/// Response from the authenticated member_card endpoint.
/// No token, PIN, or Drive identifier is part of this model.
class MemberCardData {
  final String idAnggota;
  final String noAnggota;
  final String nama;
  final String unitKerja;
  final String jabatan;
  final String tanggalMasuk;
  final String status;
  final bool photoAvailable;
  final Uri verificationUrl;
  final DateTime qrExpiresAt;
  final DateTime issuedAt;

  const MemberCardData._({
    required this.idAnggota,
    required this.noAnggota,
    required this.nama,
    required this.unitKerja,
    required this.jabatan,
    required this.tanggalMasuk,
    required this.status,
    required this.photoAvailable,
    required this.verificationUrl,
    required this.qrExpiresAt,
    required this.issuedAt,
  });

  static String normalizeId(String id) => id.trim().toUpperCase();

  factory MemberCardData.fromApi(
    Map<String, dynamic> data, {
    required String expectedMemberId,
    required String apiUrl,
  }) {
    final rawMember = data['member'];
    if (rawMember is! Map) {
      throw const FormatException('Data kartu belum tersedia.');
    }
    String str(String key) {
      final value = rawMember[key];
      if (value is! String) {
        throw const FormatException('Format profil kartu tidak valid.');
      }
      return value.trim();
    }

    final id = str('idAnggota');
    final name = str('nama');
    final no = str('noAnggota');
    final status = str('status').toUpperCase();
    if (id.isEmpty || normalizeId(id) != normalizeId(expectedMemberId) ||
        name.isEmpty || no.isEmpty || status != 'AKTIF') {
      throw const FormatException('Identitas kartu tidak sesuai.');
    }
    final rawUrl = data['verificationUrl'];
    final rawExpiry = data['qrExpiresAt'];
    final rawIssued = data['issuedAt'];
    final ref = Uri.tryParse(apiUrl);
    final uri = rawUrl is String ? Uri.tryParse(rawUrl) : null;
    final expiry = rawExpiry is String ? DateTime.tryParse(rawExpiry) : null;
    final issued = rawIssued is String ? DateTime.tryParse(rawIssued) : null;
    if (ref == null || uri == null || uri.scheme != 'https' ||
        uri.host != 'script.google.com' || uri.userInfo.isNotEmpty ||
        uri.port != 443 || uri.hasFragment ||
        uri.host != ref.host || uri.path != ref.path ||
        !RegExp(r'^/macros/s/[A-Za-z0-9_-]+/exec$').hasMatch(uri.path)) {
      throw const FormatException('URL verifikasi tidak dikenal.');
    }
    final query = uri.queryParametersAll;
    final qr = query['qr'];
    if (query.length != 2 || query['page']?.length != 1 ||
        query['page']!.single != 'verifikasianggota' ||
        qr == null || qr.length != 1 ||
        !RegExp(r'^v1\.[A-Za-z0-9_-]{43}\.\d{13}\.[A-Za-z0-9_-]{43}$')
            .hasMatch(qr.single)) {
      throw const FormatException('Format QR tidak valid.');
    }
    final tokenExpiry = int.tryParse(qr.single.split('.')[2]);
    if (expiry == null || issued == null || tokenExpiry == null ||
        expiry.millisecondsSinceEpoch != tokenExpiry ||
        !expiry.isAfter(issued) ||
        expiry.difference(issued) > const Duration(days: 7) ||
        data['photoAvailable'] is! bool) {
      throw const FormatException('Masa berlaku kartu tidak valid.');
    }

    return MemberCardData._(
      idAnggota: id,
      noAnggota: no,
      nama: name,
      unitKerja: str('unitKerja'),
      jabatan: str('jabatan'),
      tanggalMasuk: str('tanggalMasuk'),
      status: status,
      photoAvailable: data['photoAvailable'] as bool,
      verificationUrl: uri,
      qrExpiresAt: expiry.toUtc(),
      issuedAt: issued.toUtc(),
    );
  }

  bool get qrExpired => !qrExpiresAt.isAfter(DateTime.now().toUtc());
}

class MemberCardPhoto {
  static const int maxBytes = 1024 * 1024;
  final String status;
  final Uint8List? bytes;

  const MemberCardPhoto._(this.status, this.bytes);

  factory MemberCardPhoto.fromApi(Map<String, dynamic> data) {
    final status = data['status'];
    if (status is! String || !const {
      'READY', 'MISSING', 'TOO_LARGE', 'UNSUPPORTED', 'UNAVAILABLE',
    }.contains(status)) {
      throw const FormatException('Status foto tidak dikenal.');
    }

    if (status != 'READY') {
      if (data['base64'] != null || data['mimeType'] != null) {
        throw const FormatException('Respons foto tidak konsisten.');
      }
      return MemberCardPhoto._(status, null);
    }

    final mime = data['mimeType'];
    final raw = data['base64'];
    if (raw is! String || raw.isEmpty ||
        raw.length > ((maxBytes + 2) ~/ 3) * 4 ||
        !const {'image/jpeg', 'image/png', 'image/webp'}.contains(mime)) {
      throw const FormatException('Format atau ukuran foto tidak valid.');
    }
    final bytes = base64Decode(raw);
    if (bytes.isEmpty || bytes.length > maxBytes ||
        !_imageSignature(bytes, mime as String)) {
      throw const FormatException('Isi foto tidak valid.');
    }
    return MemberCardPhoto._(status, bytes);
  }

  static bool _imageSignature(Uint8List b, String mime) {
    bool starts(List<int> signature, [int offset = 0]) {
      if (b.length < offset + signature.length) return false;
      for (var i = 0; i < signature.length; i++) {
        if (b[i + offset] != signature[i]) return false;
      }
      return true;
    }
    switch (mime) {
      case 'image/jpeg':
        return starts([255, 216, 255]);
      case 'image/png':
        return starts([137, 80, 78, 71, 13, 10, 26, 10]);
      case 'image/webp':
        return starts([82, 73, 70, 70]) && starts([87, 69, 66, 80], 8);
      default:
        return false;
    }
  }
}

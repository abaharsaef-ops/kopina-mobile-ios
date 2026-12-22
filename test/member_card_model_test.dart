import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/models/member_card_model.dart';

const api = 'https://script.google.com/macros/s/DEMO_DEPLOYMENT/exec';
String signedShape(int expiry) =>
    'v1.${List.filled(43, 'A').join()}.$expiry.${List.filled(43, 'B').join()}';

Map<String, dynamic> validCard() {
  final issued = DateTime.now().toUtc();
  final expiry = issued.add(const Duration(days: 7));
  return {
    'member': {
      'idAnggota': 'DEMO-1', 'noAnggota': 'KPA-DEMO',
      'nama': 'Anggota Contoh', 'unitKerja': 'Unit Contoh',
      'jabatan': '', 'tanggalMasuk': '2026-05-01', 'status': 'AKTIF',
    },
    'photoAvailable': true,
    'verificationUrl': '$api?page=verifikasianggota&qr=${signedShape(expiry.millisecondsSinceEpoch)}',
    'qrExpiresAt': DateTime.fromMillisecondsSinceEpoch(
      expiry.millisecondsSinceEpoch, isUtc: true,
    ).toIso8601String(),
    // Keep issuance consistent with epoch-millisecond precision of the API.
    'issuedAt': DateTime.fromMillisecondsSinceEpoch(
      issued.millisecondsSinceEpoch, isUtc: true,
    ).toIso8601String(),
  };
}

MemberCardData parse(Map<String, dynamic> v) =>
    MemberCardData.fromApi(v, expectedMemberId: 'DEMO-1', apiUrl: api);

void main() {
  test('valid response is parsed with the verified member', () {
    final result = parse(validCard());
    expect(result.noAnggota, 'KPA-DEMO');
    expect(result.photoAvailable, isTrue);
    expect(result.qrExpired, isFalse);
  });
  test('different member rejected', () {
    final v = validCard();
    v['member']['idAnggota'] = 'DEMO-2';
    expect(() => parse(v), throwsFormatException);
  });
  test('inactive member rejected', () {
    final v = validCard();
    v['member']['status'] = 'NONAKTIF';
    expect(() => parse(v), throwsFormatException);
  });
  test('external URL rejected', () {
    final v = validCard();
    v['verificationUrl'] = (v['verificationUrl'] as String).replaceFirst(
        'script.google.com', 'example.invalid');
    expect(() => parse(v), throwsFormatException);
  });
  test('different deployment rejected', () {
    final v = validCard();
    v['verificationUrl'] = (v['verificationUrl'] as String).replaceFirst(
        'DEMO_DEPLOYMENT', 'OTHER_DEPLOYMENT');
    expect(() => parse(v), throwsFormatException);
  });
  test('duplicate QR rejected', () {
    final v = validCard();
    v['verificationUrl'] = '${v['verificationUrl']}&qr=duplicate';
    expect(() => parse(v), throwsFormatException);
  });
  test('extra query field rejected', () {
    final v = validCard();
    v['verificationUrl'] = '${v['verificationUrl']}&token=dummy';
    expect(() => parse(v), throwsFormatException);
  });
  test('wrong QR route rejected', () {
    final v = validCard();
    v['verificationUrl'] = (v['verificationUrl'] as String)
        .replaceFirst('verifikasianggota', 'dashboard');
    expect(() => parse(v), throwsFormatException);
  });
  test('QR expiry mismatch rejected', () {
    final v = validCard();
    v['qrExpiresAt'] = DateTime.now().toUtc().add(const Duration(hours: 1)).toIso8601String();
    expect(() => parse(v), throwsFormatException);
  });
  test('expired QR is marked expired', () {
    final v = validCard();
    final expiry = DateTime.now().toUtc().subtract(const Duration(hours: 1));
    final issued = expiry.subtract(const Duration(days: 7));
    v['qrExpiresAt'] = DateTime.fromMillisecondsSinceEpoch(expiry.millisecondsSinceEpoch, isUtc:true).toIso8601String();
    v['issuedAt'] = DateTime.fromMillisecondsSinceEpoch(issued.millisecondsSinceEpoch, isUtc:true).toIso8601String();
    v['verificationUrl'] = '$api?page=verifikasianggota&qr=${signedShape(expiry.millisecondsSinceEpoch)}';
    expect(parse(v).qrExpired, isTrue);
  });
  test('missing photo has no bytes', () {
    final p = MemberCardPhoto.fromApi({
      'status':'MISSING','mimeType':null,'base64':null,
    });
    expect(p.bytes, isNull);
  });
  test('JPEG bytes decoded', () {
    final b = [255,216,255,0];
    final p = MemberCardPhoto.fromApi({
      'status':'READY','mimeType':'image/jpeg','base64':base64Encode(b),
    });
    expect(p.bytes, orderedEquals(b));
  });
  test('wrong MIME rejected', () {
    expect(() => MemberCardPhoto.fromApi({
      'status':'READY','mimeType':'text/html','base64':base64Encode([1,2,3]),
    }), throwsFormatException);
  });
  test('wrong file signature rejected', () {
    expect(() => MemberCardPhoto.fromApi({
      'status':'READY','mimeType':'image/jpeg','base64':base64Encode([1,2,3]),
    }), throwsFormatException);
  });
  test('oversize payload rejected', () {
    expect(() => MemberCardPhoto.fromApi({
      'status':'READY','mimeType':'image/jpeg',
      'base64':base64Encode(List.filled(MemberCardPhoto.maxBytes+1, 0)),
    }), throwsFormatException);
  });
  test('unavailable photo must not include bytes', () {
    expect(() => MemberCardPhoto.fromApi({
      'status':'UNAVAILABLE','mimeType':'image/jpeg','base64':'abc',
    }), throwsFormatException);
  });
}

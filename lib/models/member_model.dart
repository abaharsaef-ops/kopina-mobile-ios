
class MemberModel {
  final String idAnggota;
  final String noAnggota;
  final String nama;
  final String unitKerja;
  final String status;

  final int tahunBuku;
  final DateTime? updatedAt;

  final double? simpananPokok;
  final double simpananWajib;
  final double simpananSukarela;
  final double totalBelanja;

  final double shuWajib;
  final double shuSukarela;
  final double shuJasa;

  const MemberModel({
    required this.idAnggota,
    required this.noAnggota,
    required this.nama,
    required this.unitKerja,
    required this.status,
    required this.tahunBuku,
    this.updatedAt,
    this.simpananPokok,
    required this.simpananWajib,
    required this.simpananSukarela,
    required this.totalBelanja,
    required this.shuWajib,
    required this.shuSukarela,
    required this.shuJasa,
  });

  String get snapshotLabel {
    final t = updatedAt?.toUtc().add(const Duration(hours: 7));
    if (t == null) return 'Waktu pembaruan tidak tersedia';
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Data server: ${two(t.day)}/${two(t.month)}/${t.year} ${two(t.hour)}:${two(t.minute)} WIB';
  }

  double get subtotalSimpanan =>
      simpananWajib + simpananSukarela;

  double? get totalSimpanan =>
      simpananPokok == null
          ? null
          : simpananPokok! + subtotalSimpanan;

  double get totalShu =>
      shuWajib + shuSukarela + shuJasa;
}



class ShoppingModel {
  final String trxId;
  final DateTime tanggal;
  final String unit;
  final String namaPembeli;
  final bool isAnak;
  final double nominal;

  const ShoppingModel({
    required this.trxId,
    required this.tanggal,
    required this.unit,
    required this.namaPembeli,
    required this.isAnak,
    required this.nominal,
  });

  String get jenisPembeli =>
      isAnak ? 'Anak anggota' : 'Anggota sendiri';
}


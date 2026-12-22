
class TepokiPayment {
  final int angsuranKe;
  final DateTime tanggal;
  final double nominal;

  const TepokiPayment({
    required this.angsuranKe,
    required this.tanggal,
    required this.nominal,
  });
}

class TepokiModel {
  final String id;
  final String namaBarang;
  final String kategori;
  final DateTime tanggalAkad;
  final double hargaPerolehan;
  final double margin;
  final double uangMuka;
  final int tenor;
  final List<TepokiPayment> payments;

  const TepokiModel({
    required this.id,
    required this.namaBarang,
    required this.kategori,
    required this.tanggalAkad,
    required this.hargaPerolehan,
    required this.margin,
    required this.uangMuka,
    required this.tenor,
    required this.payments,
  });

  double get hargaJual =>
      hargaPerolehan + margin;

  double get totalPembiayaan =>
      hargaJual - uangMuka;

  double get angsuranBulanan =>
      tenor > 0 ? totalPembiayaan / tenor : 0;

  double get totalDibayar =>
      payments.fold<double>(
        0,
            (sum, item) => sum + item.nominal,
      );

  double get sisaKewajiban =>
      (totalPembiayaan - totalDibayar)
          .clamp(0.0, double.infinity)
          .toDouble();

  bool get isLunas => sisaKewajiban <= 0;

  String get status =>
      isLunas ? 'LUNAS' : 'AKTIF';

  double get progress {
    if (totalPembiayaan <= 0) return 1;

    return (totalDibayar / totalPembiayaan)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  int get angsuranTerbayar {
    if (angsuranBulanan <= 0) return 0;

    return (totalDibayar / angsuranBulanan)
        .floor()
        .clamp(0, tenor)
        .toInt();
  }
}



import '../models/tepoki_model.dart';

class MockTepokiService {
  static List<TepokiModel> getFinancings() {
    return [
      TepokiModel(
        id: 'TPK-DEMO-001',
        namaBarang: 'HP Samsung',
        kategori: 'Elektronik',
        tanggalAkad: DateTime(2026, 8, 1),
        hargaPerolehan: 4500000,
        margin: 900000,
        uangMuka: 0,
        tenor: 12,
        payments: List.generate(
          4,
              (index) => TepokiPayment(
            angsuranKe: index + 1,
            tanggal: DateTime(2026, 9 + index, 1),
            nominal: 450000,
          ),
        ),
      ),
      TepokiModel(
        id: 'TPK-DEMO-002',
        namaBarang: 'Peralatan rumah tangga',
        kategori: 'Peralatan Rumah Tangga',
        tanggalAkad: DateTime(2026, 5, 1),
        hargaPerolehan: 1000000,
        margin: 200000,
        uangMuka: 0,
        tenor: 6,
        payments: List.generate(
          6,
              (index) => TepokiPayment(
            angsuranKe: index + 1,
            tanggal: DateTime(2026, 6 + index, 1),
            nominal: 200000,
          ),
        ),
      ),
    ];
  }
}


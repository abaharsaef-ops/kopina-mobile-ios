
import '../models/shopping_model.dart';

class MockShoppingService {
  static List<ShoppingModel> getTransactions(
      int tahunBuku,
      ) {
    return [
      ShoppingModel(
        trxId: 'DEMO-001',
        tanggal: DateTime(tahunBuku, 12, 8, 9, 15),
        unit: 'Toko Putra',
        namaPembeli: 'Anggota Demo',
        isAnak: false,
        nominal: 125000,
      ),
      ShoppingModel(
        trxId: 'DEMO-002',
        tanggal: DateTime(tahunBuku, 12, 7, 16, 30),
        unit: 'Foodcourt Putra',
        namaPembeli: 'Anak Demo 1',
        isAnak: true,
        nominal: 25000,
      ),
      ShoppingModel(
        trxId: 'DEMO-003',
        tanggal: DateTime(tahunBuku, 12, 6, 13, 20),
        unit: 'Toko Putri',
        namaPembeli: 'Anak Demo 2',
        isAnak: true,
        nominal: 45000,
      ),
      ShoppingModel(
        trxId: 'DEMO-004',
        tanggal: DateTime(tahunBuku, 11, 28, 10, 10),
        unit: 'Toko Putra',
        namaPembeli: 'Anggota Demo',
        isAnak: false,
        nominal: 175000,
      ),
    ];
  }
}


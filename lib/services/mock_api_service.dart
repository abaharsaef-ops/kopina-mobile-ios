
import '../core/app_config.dart';
import '../models/member_model.dart';
import '../models/menu_model.dart';

class MockApiService {
  MockApiService._();

  static Future<MemberModel?> login(
      String username,
      String pin,
      ) async {
    if (!AppConfig.mockMode) {
      throw StateError('Mode simulasi tidak aktif.');
    }

    await Future.delayed(
      const Duration(milliseconds: 700),
    );

    if (username.trim().toUpperCase() != 'KPA-DEMO' ||
        pin != '123456') {
      return null;
    }

    return const MemberModel(
      idAnggota: 'DEMO-001',
      noAnggota: 'KPA-DEMO',
      nama: 'Anggota Demo',
      unitKerja: 'Divisi Ekonomi',
      status: 'AKTIF',
      tahunBuku: 2026,
      simpananPokok: AppConfig.simpananPokok,
      simpananWajib: 750000,
      simpananSukarela: 2500000,
      totalBelanja: 8750000,
      shuWajib: 425000,
      shuSukarela: 350000,
      shuJasa: 650000,
    );
  }

  static List<MenuModel> getMenus() {
    if (!AppConfig.mockMode) {
      throw StateError('Mode simulasi tidak aktif.');
    }

    const menus = [
      MenuModel(
        menuId: 'M001',
        menuName: 'Simpanan',
        description: 'Informasi simpanan anggota',
        icon: 'wallet',
        menuType: 'NATIVE',
        target: 'savings',
        sortOrder: 1,
        isActive: true,
      ),
      MenuModel(
        menuId: 'M002',
        menuName: 'SHU',
        description: 'Estimasi SHU anggota',
        icon: 'pie_chart',
        menuType: 'NATIVE',
        target: 'shu',
        sortOrder: 2,
        isActive: true,
      ),
      MenuModel(
        menuId: 'M003',
        menuName: 'Sembako',
        description: 'Belanja kebutuhan pokok',
        icon: 'shopping_basket',
        menuType: 'WEB',
        target: '',
        sortOrder: 3,
        isActive: true,
      ),
      MenuModel(
        menuId: 'M004',
        menuName: 'TEPOKI',
        description: 'Layanan pembiayaan anggota',
        icon: 'payments',
        menuType: 'NATIVE',
        target: 'tepoki',
        sortOrder: 4,
        isActive: true,
      ),
      MenuModel(
        menuId: 'M005',
        menuName: 'Belanja',
        description: 'Riwayat belanja anggota',
        icon: 'shopping_cart',
        menuType: 'NATIVE',
        target: 'shopping',
        sortOrder: 5,
        isActive: true,
      ),

      MenuModel(
        menuId: 'M007',
        menuName: 'PUJASARI',
        description: 'Layanan mitra PUJASARI',
        icon: 'restaurant',
        menuType: 'WEB',
        target: '',
        sortOrder: 7,
        isActive: true,
      ),
      MenuModel(
        menuId: 'M008',
        menuName: 'RAT',
        description: 'Rapat Anggota Tahunan',
        icon: 'groups',
        menuType: 'NATIVE',
        target: 'rat',
        sortOrder: 8,
        isActive: true,
      ),
      MenuModel(
        menuId: 'M009',
        menuName: 'Pengaduan',
        description: 'Saran dan pengaduan anggota',
        icon: 'support_agent',
        menuType: 'FORM',
        target: '',
        sortOrder: 9,
        isActive: true,
      ),
      MenuModel(
        menuId: 'M010',
        menuName: 'Kartu Anggota',
        description: 'Identitas digital anggota',
        icon: 'badge',
        menuType: 'NATIVE',
        target: 'member_card',
        sortOrder: 10,
        isActive: true,
      ),
    ];

    return menus.where((m) => m.isActive).toList()
      ..sort((a, b) =>
          a.sortOrder.compareTo(b.sortOrder));
  }
}


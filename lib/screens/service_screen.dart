
import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../models/member_model.dart';

class ServiceScreen extends StatefulWidget {
  final MemberModel member;
  final String service;

  const ServiceScreen({
    super.key,
    required this.member,
    required this.service,
  });

  @override
  State<ServiceScreen> createState() =>
      _ServiceScreenState();
}

class _ServiceScreenState
    extends State<ServiceScreen> {
  String _category = 'Simpanan';

  static const _categories = [
    'Simpanan',
    'SHU',
    'TEPOKI',
    'Sembako',
    'PUJASARI',
    'Transaksi Belanja',
    'Aplikasi',
    'Saran dan Masukan',
    'Lainnya',
  ];

  final _subject = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _subject.dispose();
    _description.dispose();
    super.dispose();
  }

  String get _title {
    switch (widget.service) {
      case 'sembako':
        return 'Sembako KOPINA';
      case 'pujasari':
        return 'PUJASARI';
      case 'complaint':
        return 'Pengaduan Anggota';
      default:
        return 'Layanan Anggota';
    }
  }

  Widget _panel({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: child,
    );
  }

  Widget _heading(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppTheme.textPrimary,
      ),
    );
  }

  Widget _identity() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'IDENTITAS ANGGOTA',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.member.nama,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.member.noAnggota,
            style: const TextStyle(
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _feature(
      IconData icon,
      String title,
      String description,
      ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        icon,
        color: AppTheme.primary,
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(description),
    );
  }

  Widget _disabledButton(
      IconData icon,
      String label,
      ) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: null,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }

  Widget _sembako() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading('Layanan Sembako'),
          const SizedBox(height: 10),
          const Text(
            'Layanan kebutuhan pokok '
                'khusus anggota KOPINA.',
          ),
          const SizedBox(height: 16),
          _feature(
            Icons.shopping_basket_outlined,
            'Katalog Produk',
            'Informasi produk dan harga.',
          ),
          _feature(
            Icons.shopping_cart_outlined,
            'Pemesanan',
            'Pemesanan kebutuhan pokok.',
          ),
          _feature(
            Icons.receipt_long_outlined,
            'Riwayat Pesanan',
            'Informasi status pesanan.',
          ),
          const SizedBox(height: 16),
          _disabledButton(
            Icons.open_in_new,
            'Buka Layanan Sembako',
          ),
          const SizedBox(height: 10),
          const Text(
            'Akses otomatis akan diaktifkan '
                'setelah integrasi server.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pujasari() {
    return Column(
      children: [
        _panel(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              _heading('Tentang PUJASARI'),
              const SizedBox(height: 10),
              const Text(
                'Pusat Jajan Santri merupakan '
                    'layanan kemitraan usaha bagi '
                    'anggota KOPINA.',
              ),
              const SizedBox(height: 14),
              _feature(
                Icons.store_outlined,
                'Kemitraan Kios',
                'Informasi peluang kemitraan.',
              ),
              _feature(
                Icons.description_outlined,
                'Ketentuan Kemitraan',
                'Informasi persyaratan mitra.',
              ),
              _feature(
                Icons.assignment_outlined,
                'Status Pengajuan',
                'Informasi pengajuan kemitraan.',
              ),
              const SizedBox(height: 12),
              _disabledButton(
                Icons.description_outlined,
                'Informasi Kemitraan',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _panel(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              _heading('Portal Mitra'),
              const SizedBox(height: 10),
              const Text(
                'Akses khusus mitra PUJASARI '
                    'yang telah terverifikasi.',
              ),
              const SizedBox(height: 12),
              _feature(
                Icons.bar_chart,
                'Omzet Penjualan',
                'Rekap penjualan kios.',
              ),
              _feature(
                Icons.payments_outlined,
                'Pencairan',
                'Informasi pencairan hasil penjualan.',
              ),
              const SizedBox(height: 12),
              _disabledButton(
                Icons.lock_outline,
                'Buka Portal Mitra',
              ),
              const SizedBox(height: 10),
              const Text(
                'Status kemitraan belum diverifikasi.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _complaint() {
    return Column(
      children: [
        _panel(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              _heading('Pengaduan Baru'),
              const SizedBox(height: 18),
              const Text('Kategori'),
              const SizedBox(height: 8),
              DropdownButton<String>(
                isExpanded: true,
                value: _category,
                items: _categories.map((item) {
                  return DropdownMenuItem<String>(
                    value: item,
                    child: Text(item),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _category = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _subject,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Judul Pengaduan',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _description,
                minLines: 4,
                maxLines: 6,
                maxLength: 2000,
                decoration: const InputDecoration(
                  labelText: 'Uraian Pengaduan',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              _disabledButton(
                Icons.send_outlined,
                'Kirim Pengaduan',
              ),
              const SizedBox(height: 10),
              const Text(
                'Pengiriman belum diaktifkan. '
                    'Data tidak dikirim ke server.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _panel(
          child: Column(
            children: [
              _heading('Riwayat Pengaduan'),
              const SizedBox(height: 20),
              const Icon(
                Icons.inbox_outlined,
                size: 48,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(height: 12),
              const Text(
                'Belum ada pengaduan.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _content() {
    switch (widget.service) {
      case 'sembako':
        return _sembako();
      case 'pujasari':
        return _pujasari();
      case 'complaint':
        return _complaint();
      default:
        return const Text(
          'Layanan belum tersedia.',
        );
    }
  }

  Widget _simulationBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'MODE SIMULASI - DATA FIKTIF',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFF92400E),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _identity(),
            const SizedBox(height: 20),
            _content(),
            const SizedBox(height: 20),
            _simulationBanner(),
          ],
        ),
      ),
    );
  }
}


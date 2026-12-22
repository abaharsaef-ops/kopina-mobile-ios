
import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/currency_formatter.dart';
import '../models/member_model.dart';

class ShuScreen extends StatelessWidget {
  final MemberModel member;

  const ShuScreen({
    super.key,
    required this.member,
  });

  static const wajibColor = Color(0xFF065F46);
  static const sukarelaColor = Color(0xFF34D399);
  static const jasaColor = Color(0xFFD4A72C);

  String _rupiah(num? value) {
    if (value == null || !value.isFinite) {
      return 'Belum tersedia';
    }
    return CurrencyFormatter.rupiah(value);
  }

  Widget _panel(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.border,
        ),
      ),
      child: child,
    );
  }

  Widget _summaryCard(num? total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF065F46),
            Color(0xFF047857),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'ESTIMASI TOTAL SHU',
                  style: TextStyle(
                    color: Color(0xFFD1FAE5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.pie_chart_outline,
                color: Colors.white,
                size: 30,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _rupiah(total),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tahun Buku ${member.tahunBuku}',
            style: const TextStyle(
              color: Colors.white70,
            ),
          ),
          const Divider(
            color: Colors.white24,
            height: 28,
          ),
          const Row(
            children: [
              Icon(
                Icons.schedule,
                color: Colors.white70,
                size: 17,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Belum ditetapkan melalui RAT',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _componentCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required num? amount,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _panel(
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: color,
                size: 25,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    _rupiah(amount),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend({
    required Color color,
    required String label,
    required num amount,
    required num total,
  }) {
    final percentage = amount / total * 100;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          Text(
            '${percentage.toStringAsFixed(1)}%',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _compositionCard(
      num? wajib,
      num? sukarela,
      num? jasa,
      ) {
    final complete = wajib != null &&
        sukarela != null &&
        jasa != null;

    final total = complete
        ? wajib + sukarela + jasa
        : 0;

    final valid = complete &&
        wajib.isFinite &&
        sukarela.isFinite &&
        jasa.isFinite &&
        wajib >= 0 &&
        sukarela >= 0 &&
        jasa >= 0 &&
        total.isFinite &&
        total > 0;

    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Komposisi SHU',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Proporsi dari masing-masing komponen SHU',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          if (valid) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    children: [
                      Container(
                        width: constraints.maxWidth *
                            wajib / total,
                        height: 16,
                        color: wajibColor,
                      ),
                      Container(
                        width: constraints.maxWidth *
                            sukarela / total,
                        height: 16,
                        color: sukarelaColor,
                      ),
                      Expanded(
                        child: Container(
                          height: 16,
                          color: jasaColor,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            _legend(
              color: wajibColor,
              label: 'Simpanan Wajib',
              amount: wajib,
              total: total,
            ),
            _legend(
              color: sukarelaColor,
              label: 'Simpanan Sukarela',
              amount: sukarela,
              total: total,
            ),
            _legend(
              color: jasaColor,
              label: 'Jasa Anggota',
              amount: jasa,
              total: total,
            ),
          ] else
            const Text(
              'Komposisi belum dapat ditampilkan.',
              style: TextStyle(
                color: AppTheme.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _consistencyCard(
      num? wajib,
      num? sukarela,
      num? jasa,
      num? total,
      ) {
    final complete = wajib != null &&
        sukarela != null &&
        jasa != null &&
        total != null &&
        wajib.isFinite &&
        sukarela.isFinite &&
        jasa.isFinite &&
        total.isFinite;

    final difference = complete
        ? total - (wajib + sukarela + jasa)
        : null;

    final consistent = difference != null &&
        difference.abs() <= 0.0500001;

    final color = consistent
        ? AppTheme.primary
        : const Color(0xFF92400E);

    final message = !complete
        ? 'Data SHU belum lengkap.'
        : consistent
        ? 'Total SHU sesuai dengan rincian komponen.'
        : 'Terdapat selisih pada rincian SHU. '
        'Silakan hubungi Admin KOPINA.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: consistent
            ? const Color(0xFFECFDF5)
            : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            consistent
                ? Icons.check_circle_outline
                : Icons.info_outline,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _participationCard() {
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Partisipasi Ekonomi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Total Belanja Anggota',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _rupiah(member.totalBelanja),
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Partisipasi belanja menjadi salah satu '
                'dasar perhitungan SHU jasa anggota.',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _informationCard() {
    return _panel(
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: AppTheme.primary,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tentang SHU KOPINA',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Text(
            'SHU merupakan bagian hasil usaha koperasi '
                'yang dialokasikan kepada anggota sesuai '
                'ketentuan pembagian SHU.',
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Estimasi SHU dapat berubah mengikuti '
                'laba koperasi, simpanan dan partisipasi '
                'ekonomi anggota.',
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Besaran SHU final mengikuti keputusan RAT.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final num wajib = member.shuWajib;
    final num sukarela = member.shuSukarela;
    final num jasa = member.shuJasa;
    final num total = member.totalShu;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SHU Anggota',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _summaryCard(total),
            const SizedBox(height: 24),

            const Text(
              'Rincian Perolehan SHU',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),

            const SizedBox(height: 14),

            _componentCard(
              title: 'SHU Simpanan Wajib',
              description:
              'Berdasarkan simpanan wajib anggota',
              icon: Icons.calendar_month_outlined,
              color: wajibColor,
              amount: wajib,
            ),

            _componentCard(
              title: 'SHU Simpanan Sukarela',
              description:
              'Berdasarkan dasar simpanan tertimbang',
              icon: Icons.savings_outlined,
              color: sukarelaColor,
              amount: sukarela,
            ),

            _componentCard(
              title: 'SHU Jasa Anggota',
              description:
              'Berdasarkan partisipasi belanja',
              icon: Icons.shopping_cart_outlined,
              color: jasaColor,
              amount: jasa,
            ),

            const SizedBox(height: 8),

            _compositionCard(
              wajib,
              sukarela,
              jasa,
            ),

            const SizedBox(height: 14),

            _consistencyCard(
              wajib,
              sukarela,
              jasa,
              total,
            ),

            const SizedBox(height: 16),

            _participationCard(),

            const SizedBox(height: 16),

            _informationCard(),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                member.snapshotLabel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF92400E),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}


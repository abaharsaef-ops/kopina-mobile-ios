
import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/currency_formatter.dart';
import '../models/member_model.dart';
import '../services/live_api_service.dart';

class SavingsScreen extends StatefulWidget {
  final MemberModel member;

  const SavingsScreen({
    super.key,
    required this.member,
  });

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  MemberModel get member => widget.member;
  late int _year;
  int _month = 0, _page = 0, _request = 0;
  String _type = 'ALL';
  bool _loading = false, _more = false;
  String? _error;
  List<int> _years = [];
  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _summary;

  @override
  void initState() {
    super.initState();
    _year = member.tahunBuku;
    _years = [_year];
    _load();
  }

  Future<void> _load({bool append = false}) async {
    if (append && (_loading || !_more)) return;
    final request = ++_request;
    final page = append ? _page + 1 : 1;
    setState(() {
      _loading = true;
      _error = null;
      if (!append) {
        _items = []; _summary = null; _more = false; _page = 0;
      }
    });
    try {
      final d = await LiveApiService.savingsHistory(
        year: _year, month: _month, type: _type, page: page,
      );
      if (!mounted || request != _request) return;
      final rows = (d['items'] as List).map((x) => Map<String, dynamic>.from(x as Map)).toList();
      final summary = Map<String, dynamic>.from(d['summary'] as Map);
      final pagination = d['pagination'] as Map;
      final years = <int>{_year, member.tahunBuku, ...(d['availableYears'] as List).map((x) => (x as num).toInt())}.toList()..sort((a,b) => b.compareTo(a));
      if (d['tahunBuku'] != _year || d['bulan'] != _month || d['jenis'] != _type || pagination['page'] != page) {
        throw StateError('Filter respons tidak sesuai.');
      }
      for (final row in rows) {
        if (row['nominal'] is! num || !['IN','OUT'].contains(row['arah'])) throw StateError('Mutasi tidak valid.');
      }
      for (final key in ['totalMasuk','totalKeluar','mutasiBersih','totalTransaksi']) {
        if (summary[key] is! num) throw StateError('Ringkasan tidak valid.');
      }
      setState(() {
        _years = years;
        final keys = _items.map((x) => '${x['jenisSimpanan']}:${x['idTransaksi']}').toSet();
        _items.addAll(rows.where((x) => keys.add('${x['jenisSimpanan']}:${x['idTransaksi']}')));
        _summary = summary;
        _page = page;
        _more = pagination['hasMore'] == true;
      });
    } on LiveApiException catch (e) {
      if (!mounted || request != _request) return;
      if (e.sessionInvalid) {
        LiveApiService.logout();
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() => _error = 'Riwayat belum dapat dimuat. Silakan coba lagi.');
    } catch (_) {
      if (mounted && request == _request) setState(() => _error = 'Riwayat belum dapat dimuat. Periksa koneksi dan coba lagi.');
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  String _rupiah(num value) {
    return CurrencyFormatter.rupiah(value);
  }

  Widget _summaryCard() {
    final total = member.totalSimpanan;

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
          Row(
            children: [
              Expanded(
                child: Text(
                  total == null
                      ? 'SIMPANAN WAJIB + SUKARELA'
                      : 'TOTAL SIMPANAN',
                  style: const TextStyle(
                    color: Color(0xFFD1FAE5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 30,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _rupiah(total ?? member.subtotalSimpanan),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Colors.white,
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
          Text(
            total == null
                ? 'Belum termasuk simpanan pokok'
                : 'Termasuk seluruh jenis simpanan',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _savingCard({
    required String title,
    required String description,
    required IconData icon,
    required double? amount,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
              color: AppTheme.primary,
              size: 26,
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
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  amount == null
                      ? 'Belum tersedia'
                      : _rupiah(amount),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: amount == null
                        ? AppTheme.textSecondary
                        : AppTheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend({
    required Color color,
    required String label,
    required double percentage,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$label ${percentage.toStringAsFixed(1)}%',
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }


  Widget _compositionCard() {
    final pokok = member.simpananPokok;
    final wajib = member.simpananWajib;
    final sukarela = member.simpananSukarela;

    final amounts = <double>[
      ?pokok,
      wajib,
      sukarela,
    ];

    final labels = <String>[
      if (pokok != null) 'Pokok',
      'Wajib',
      'Sukarela',
    ];

    final colors = <Color>[
      if (pokok != null) AppTheme.primary,
      const Color(0xFF34D399),
      const Color(0xFF93C5FD),
    ];

    final total = amounts.fold<double>(
      0,
          (sum, amount) => sum + amount,
    );

    final valid = amounts.every(
          (amount) => amount.isFinite && amount >= 0,
    ) && total.isFinite && total > 0;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Komposisi Simpanan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            pokok == null
                ? 'Simpanan wajib dan sukarela'
                : 'Simpanan pokok, wajib dan sukarela',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          if (valid) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    children: [
                      for (int i = 0;
                      i < amounts.length - 1;
                      i++)
                        Container(
                          width: constraints.maxWidth *
                              amounts[i] / total,
                          height: 14,
                          color: colors[i],
                        ),
                      Expanded(
                        child: Container(
                          height: 14,
                          color: colors.last,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (int i = 0; i < amounts.length; i++)
                  _legend(
                    color: colors[i],
                    label: labels[i],
                    percentage: amounts[i] / total * 100,
                  ),
              ],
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


  Widget _historyCard() {
    const months = ['Semua bulan','Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
    final summary = _summary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Expanded(child: Text('Riwayat Mutasi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))), IconButton(tooltip: 'Perbarui riwayat', onPressed: _loading ? null : () => _load(), icon: const Icon(Icons.refresh))]),
        const Text('Simpanan wajib dan sukarela. Saldo di atas mengikuti tahun buku aktif.'),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final entry in const {'ALL':'Semua','WAJIB':'Wajib','SUKARELA':'Sukarela'}.entries)
            ChoiceChip(label: Text(entry.value), selected: _type == entry.key, onSelected: (selected) { if (selected) { setState(() => _type = entry.key); _load(); } }),
        ]),
        Row(children: [
          Expanded(child: DropdownButton<int>(isExpanded: true, value: _year, items: _years.map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(), onChanged: (y) { if (y != null) { setState(() => _year = y); _load(); } })),
          const SizedBox(width: 12),
          Expanded(child: DropdownButton<int>(isExpanded: true, value: _month, items: List.generate(months.length, (i) => DropdownMenuItem(value: i, child: Text(months[i]))), onChanged: (m) { if (m != null) { setState(() => _month = m); _load(); } })),
        ]),
        if (summary != null) ...[
          const Divider(),
          Text('Masuk: ${_rupiah(summary['totalMasuk'] as num)}'),
          Text('Keluar: ${_rupiah(summary['totalKeluar'] as num)}'),
          Text('Mutasi bersih: ${_rupiah(summary['mutasiBersih'] as num)}', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${summary['totalTransaksi']} transaksi sesuai filter'),
        ],
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) ...[Text(_error!), TextButton(onPressed: _loading ? null : () => _load(append: _page > 0), child: const Text('Coba lagi'))],
        if (!_loading && _error == null && _items.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Text('Tidak ada transaksi sesuai filter.')),
        for (final row in _items) ...[
          const Divider(),
          ListTile(contentPadding: EdgeInsets.zero,
            leading: Icon(row['arah'] == 'IN' ? Icons.arrow_downward : Icons.arrow_upward, color: row['arah'] == 'IN' ? AppTheme.primary : Colors.red),
            title: Text('${row['jenisSimpanan']} • ${row['jenisMutasi']}'),
            subtitle: Text('${row['tanggal']}\nBukti: ${row['noBukti']} • ${row['metode']}'),
            trailing: Text('${row['arah'] == 'IN' ? '+' : '-'}${_rupiah(row['nominal'] as num)}', style: TextStyle(fontWeight: FontWeight.bold, color: row['arah'] == 'IN' ? AppTheme.primary : Colors.red)),
          ),
        ],
        if (_more && _error == null) Center(child: TextButton(onPressed: _loading ? null : () => _load(append: true), child: const Text('Muat transaksi berikutnya'))),
      ]),
    );
  }

  Widget _simulationBanner() {
    return Container(
      width: double.infinity,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Simpanan Anggota',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _summaryCard(),

            const SizedBox(height: 24),

            const Text(
              'Rincian Simpanan',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),

            const SizedBox(height: 14),

            _savingCard(
              title: 'Simpanan Pokok',
              description: 'Modal awal keanggotaan',
              icon: Icons.account_balance_outlined,
              amount: member.simpananPokok,
            ),

            _savingCard(
              title: 'Simpanan Wajib',
              description: 'Akumulasi simpanan wajib',
              icon: Icons.calendar_month_outlined,
              amount: member.simpananWajib,
            ),

            _savingCard(
              title: 'Simpanan Sukarela',
              description: 'Saldo simpanan sukarela',
              icon: Icons.savings_outlined,
              amount: member.simpananSukarela,
            ),

            const SizedBox(height: 8),

            _compositionCard(),

            const SizedBox(height: 16),

            _historyCard(),

            const SizedBox(height: 20),

            _simulationBanner(),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}


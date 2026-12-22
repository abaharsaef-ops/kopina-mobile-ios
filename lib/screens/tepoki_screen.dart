import 'dart:async';
// ignore: deprecated_member_use
import 'package:material_ui/material_ui.dart';
import '../core/currency_formatter.dart';
import '../models/member_model.dart';
import '../services/live_api_service.dart';

class TepokiScreen extends StatefulWidget {
  final MemberModel member;
  const TepokiScreen({super.key, required this.member});
  @override
  State<TepokiScreen> createState() => _TepokiScreenState();
}

class _TepokiScreenState extends State<TepokiScreen> with WidgetsBindingObserver {
  static const modes = ['summary', 'financing', 'funding'];
  static const green = Color(0xFF065F46);
  final _identity = LiveApiService.sessionIdentity;
  final _data = <String, Map<String, dynamic>>{};
  final _errors = <String, String>{};
  final _loading = <String>{};
  int _tab = 0;
  bool get _valid => identical(_identity, LiveApiService.sessionIdentity);
  String get _mode => modes[_tab];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }
  Future<void> _load({bool force = false}) async {
    final mode = _mode;
    if (!_valid || _loading.contains(mode)) return;
    setState(() { _loading.add(mode); _errors.remove(mode); });
    try {
      final result = await LiveApiService.tepoki(mode, force: force);
      if (!mounted || !_valid) return;
      setState(() => _data[mode] = result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (e is LiveApiException && e.sessionInvalid) {
          _data.clear();
          _errors[mode] = 'Sesi tidak valid. Kembali dan login ulang.';
        } else {
          _errors[mode] = 'Data gagal dimuat. Periksa koneksi dan coba lagi.';
        }
      });
    } finally {
      if (mounted) setState(() => _loading.remove(mode));
    }
  }
  Map<String, dynamic> map(Object? v) => v is Map ? Map<String, dynamic>.from(v) : {};
  List<Map<String, dynamic>> rows(Object? v) => v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
  String txt(Object? v) => v == null || v == '' ? '—' : '$v';
  String money(Object? v) => v is num && v.isFinite ? CurrencyFormatter.rupiah(v) : 'Belum tersedia';
  Widget panel(List<Widget> children) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)));
  Widget line(String label, Object? value, {bool amount = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(label)), const SizedBox(width: 12), Flexible(child: Text(amount ? money(value) : txt(value), textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600)))]));
  Widget hero(String label, Object? value) => Card(color: green, child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: Colors.white70)), const SizedBox(height: 8), Text(money(value), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold))])));
  Widget heading(String label) => Padding(padding: const EdgeInsets.fromLTRB(4, 18, 4, 6), child: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)));
  Widget empty(String label) => panel([Text(label)]);
  Widget progress(Object? v) => v is num && v.isFinite ? Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: LinearProgressIndicator(value: (v / 100).clamp(0.0, 1.0).toDouble(), color: green)) : const SizedBox.shrink();
  void select(int index) { setState(() => _tab = index); unawaited(_load()); }
  List<Widget> home(Map<String, dynamic> d) {
    final f = map(d['financing']); final p = map(d['funding']);
    final fs = map(f['summary']); final ps = map(p['summary']); final next = map(f['nextInstallment']);
    return [hero('Sisa kewajiban pembiayaan', fs['sisaPiutang']), hero('Sisa modal produktif', ps['sisaModalProduktif']),
      panel([ListTile(leading: const Icon(Icons.account_balance_wallet), title: const Text('Pembiayaan Saya'), trailing: const Icon(Icons.chevron_right), onTap: () => select(1)), ListTile(leading: const Icon(Icons.trending_up), title: const Text('Pendanaan Saya'), trailing: const Icon(Icons.chevron_right), onTap: () => select(2)), const ListTile(title: Text('Ajukan Pembiayaan'), subtitle: Text('Segera hadir'), enabled: false), const ListTile(title: Text('Danai Proyek'), subtitle: Text('Segera hadir'), enabled: false)]),
      if (next.isNotEmpty) panel([const Text('Angsuran berikutnya'), line('Barang', next['namaBarang']), line('Jatuh tempo', next['tanggalJatuhTempo']), line('Sisa tagihan', next['sisaTagihan'], amount: true)])];
  }
  List<Widget> financing(Map<String, dynamic> d) {
    final s = map(d['summary']); final contracts = rows(d['contracts']); final installments = rows(d['installments']); final payments = rows(d['payments']); final applications = rows(d['applications']);
    return [if (d['registered'] == false) empty('Belum terdaftar sebagai anggota pembiayaan.'), hero('Sisa piutang seluruh akad', s['sisaPiutang']), panel([line('Total piutang', s['totalPiutang'], amount: true), line('Sudah dibayar', s['totalTerbayar'], amount: true), line('Akad aktif', s['akadAktif']), line('Tunggakan', s['totalTunggakan'], amount: true)]), heading('Pengajuan'), if (applications.isEmpty) empty('Belum ada pengajuan.'), for (final a in applications) panel([line('Barang', a['namaBarang']), line('Status', a['status'])]), heading('Akad pembiayaan'), if (contracts.isEmpty) empty('Belum ada akad.'), for (final c in contracts) Card(child: ExpansionTile(title: Text(txt(c['namaBarang'])), subtitle: Text('${txt(c['status'])} • ${money(c['sisaPiutang'])}'), childrenPadding: const EdgeInsets.all(16), children: [line('Harga perolehan', c['hargaPerolehan'], amount: true), line('Margin', c['margin'], amount: true), line('Harga jual', c['hargaJual'], amount: true), line('Tenor (bulan)', c['tenorBulan']), line('Angsuran bulanan', c['angsuranBulanan'], amount: true), line('Angsuran lunas', c['angsuranLunas']), progress(c['progressPercent']), heading('Jadwal cicilan'), for (final i in installments.where((i) => i['akadId'] == c['akadId'])) ListTile(contentPadding: EdgeInsets.zero, title: Text('Angsuran ${txt(i['angsuranKe'])} • ${txt(i['tanggalJatuhTempo'])}'), subtitle: Text(i['tertunggak'] == true ? 'TERTUNGGAK' : txt(i['status'])), trailing: Text(money(i['sisaTagihan'])))])), heading('Riwayat pembayaran'), if (payments.isEmpty) empty('Belum ada pembayaran.'), for (final p in payments) panel([line('Barang', p['namaBarang']), line('Tanggal', p['tanggal']), line('Nominal', p['nominal'], amount: true), line('Status', p['status'])])];
  }
  List<Widget> funding(Map<String, dynamic> d) {
    final s = map(d['summary']); final portfolios = rows(d['portfolios']); final distributions = rows(d['distributions']);
    return [if (d['registered'] == false) empty('Belum terdaftar sebagai pemodal.'), hero('Sisa modal produktif', s['sisaModalProduktif']), panel([line('Total komitmen', s['totalKomitmen'], amount: true), line('Total transfer', s['totalTransfer'], amount: true), line('Pokok kembali', s['pokokKembali'], amount: true), line('Bagi hasil diterima', s['hasilDiterima'], amount: true), line('Modal akad belum aktif', s['modalAkadBelumAktif'], amount: true), line('Dana menunggu akad', s['danaMenungguAkad'], amount: true), line('Dana perlu dikembalikan', s['danaPerluDikembalikan'], amount: true), line('Dana status belum jelas', s['danaStatusBelumJelas'], amount: true), line('Hak belum dibayar', s['hakBelumDibayar'], amount: true)]), if (map(d['reconciliation'])['konsisten'] != true) empty('Perhatian: rekonsiliasi belum terkonfirmasi.'), heading('Portofolio'), if (portfolios.isEmpty) empty('Belum ada proyek pendanaan.'), for (final p in portfolios) Card(child: ExpansionTile(title: Text(txt(p['namaBarang'])), subtitle: Text(txt(p['statusAkad'] ?? p['statusProyek'])), childrenPadding: const EdgeInsets.all(16), children: [line('Transfer', p['totalTransfer'], amount: true), line('Modal produktif awal', p['modalProduktifAwal'], amount: true), line('Sisa modal produktif', p['sisaModalProduktif'], amount: true), line('Pokok kembali', p['pokokKembali'], amount: true), line('Bagi hasil', p['hasilDiterima'], amount: true), line('Menunggu akad', p['danaMenungguAkad'], amount: true), line('Akad belum aktif', p['modalAkadBelumAktif'], amount: true), line('Kelebihan dana', p['kelebihanDana'], amount: true), line('Sumber alokasi', p['sumberAlokasi']), progress(p['progressPercent'])])), heading('Riwayat distribusi'), if (distributions.isEmpty) empty('Belum ada distribusi.'), for (final r in distributions) panel([line('Proyek', r['namaBarang']), line('Pokok', r['pokok'], amount: true), line('Bagi hasil', r['hasil'], amount: true), line('Total hak', r['totalHak'], amount: true), line('Status', r['status'])])];
  }
  @override
  Widget build(BuildContext context) {
    final d = _valid ? _data[_mode] : null;
    final busy = _loading.contains(_mode);
    final error = _valid ? _errors[_mode] : 'Sesi berakhir. Silakan login ulang.';
    return Scaffold(appBar: AppBar(title: const Text('TEPOKI'), actions: [IconButton(onPressed: busy || !_valid ? null : () => _load(force: true), icon: const Icon(Icons.refresh), tooltip: 'Perbarui data')]), body: Column(children: [Row(children: [for (var i = 0; i < 3; i++) Expanded(child: TextButton(onPressed: () => select(i), child: Text(['Beranda','Pembiayaan','Pendanaan'][i], style: TextStyle(color: _tab == i ? green : Colors.grey, fontWeight: _tab == i ? FontWeight.bold : FontWeight.normal))) )]), if (busy) const LinearProgressIndicator(), Expanded(child: RefreshIndicator(onRefresh: () => _load(force: true), child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(12), children: [if (error != null) panel([Text(error), if (_valid) TextButton(onPressed: () => _load(force: true), child: const Text('Coba lagi'))]), if (d == null && busy) ...[for (var i = 0; i < 3; i++) panel([Container(height: 18, color: Colors.black12), const SizedBox(height: 12), Container(height: 28, color: Colors.black12)]), const Center(child: Text('Memuat data TEPOKI…'))], if (d != null) ...[Text('Data server: ${txt(d['updatedAt'])}', style: const TextStyle(fontSize: 12)), if (error != null) const Text('Menampilkan data terakhir yang berhasil dimuat.'), ...(_tab == 0 ? home(d) : _tab == 1 ? financing(d) : funding(d))]])))]));
  }
}

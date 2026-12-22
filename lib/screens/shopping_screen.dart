import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../core/app_theme.dart';
import '../core/currency_formatter.dart';
import '../models/member_model.dart';
import '../services/live_api_service.dart';

class ShoppingScreen extends StatefulWidget {
  final MemberModel member;
  const ShoppingScreen({super.key, required this.member});
  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  static const months = ['Semua bulan','Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
  static const buyers = {'ALL':'Semua','SELF':'Sendiri','CHILD':'Anak','MANUAL':'Manual'};
  static const sources = {'ALL':'Semua lokasi','PUTRA':'Andalus Putra','PUTRI':'Andalus Putri','PUAS PUTRI':'PUAS Putri'};
  late int _year;
  late List<int> _years;
  int _month = 0, _page = 0, _request = 0;
  String _buyer = 'ALL', _source = 'ALL';
  bool _loading = false, _more = false, _closing = false;
  String? _error;
  Map<String,dynamic>? _data;
  List<Map<String,dynamic>> _items = [];
  @override
  void initState() {
    super.initState();
    _year = widget.member.tahunBuku;
    _years = [_year];
    unawaited(_load());
  }
  String money(Object? value) => value is num ? CurrencyFormatter.rupiah(value) : 'Belum tersedia';
  Future<void> _load({bool append = false}) async {
    if (_closing || (append && (_loading || !_more))) return;
    final request = ++_request;
    final page = append ? _page + 1 : 1;
    setState(() {
      _loading = true; _error = null;
      if (!append) { _data = null; _items = []; _page = 0; _more = false; }
    });
    try {
      final d = await LiveApiService.shoppingHistory(year:_year,month:_month,buyer:_buyer,source:_source,page:page);
      if (!mounted || request != _request || _closing) return;
      final filters = d['filters'] as Map;
      final pagination = d['pagination'] as Map;
      final summary = d['summary'] as Map;
      final reconciliation = d['reconciliation'] as Map;
      final monthly = d['monthly'] as List;
      final rows = (d['items'] as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
      if (d['tahunBuku'] != _year || filters['bulan'] != _month || filters['jenisPembeli'] != _buyer || filters['sumber'] != _source || pagination['page'] != page || monthly.length != 12 || reconciliation['otomatisKonsisten'] is! bool || rows.length > 20) {
        throw StateError('Respons tidak sesuai.');
      }
      for (final k in ['totalBelanjaTercatat','totalBelanjaSendiri','totalBelanjaAnak','totalBelanjaManual','totalHasilFilter','jumlahHasilFilter']) {
        if (summary[k] is! num) throw StateError('Ringkasan tidak valid.');
      }
      for (final row in rows) {
        if (row['nominal'] is! num || row['idTransaksi'] is! String || !buyers.containsKey(row['jenisPembeli']) || row['jenisPembeli'] == 'ALL') throw StateError('Transaksi tidak valid.');
      }
      for (final m in monthly) {
        if (m is! Map || m['total'] is! num || m['bulan'] is! int || (m['bulan'] as int)<1 || (m['bulan'] as int)>12) throw StateError('Grafik tidak valid.');
      }
      final years = <int>{_year,widget.member.tahunBuku,...(d['availableYears'] as List).map((x)=>(x as num).toInt())}.toList()..sort((a,b)=>b.compareTo(a));
      setState(() {
        _years = years; _data = d; _page = page; _more = pagination['hasMore'] == true;
        final ids = _items.map((x)=>x['idTransaksi']).toSet();
        _items.addAll(rows.where((x)=>ids.add(x['idTransaksi'])));
      });
    } on LiveApiException catch (e) {
      if (!mounted || request != _request) return;
      if (e.sessionInvalid) {
        setState(() { _closing = true; _data = null; _items = []; });
        unawaited(LiveApiService.logout());
        Navigator.of(context).popUntil((route)=>route.isFirst);
        return;
      }
      setState(()=>_error='Riwayat belum dapat dimuat. Silakan coba lagi.');
    } catch (_) {
      if (mounted && request == _request) setState(()=>_error='Riwayat belum dapat dimuat. Periksa koneksi dan coba lagi.');
    } finally {
      if (mounted && request == _request && !_closing) setState(()=>_loading=false);
    }
  }
  Widget panel(Widget child) => Container(width:double.infinity,padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:AppTheme.border)),child:child);
  Widget line(String label,Object? amount) => Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[Expanded(child:Text(label)),Text(money(amount),style:const TextStyle(fontWeight:FontWeight.bold))]));
  Widget summary(Map s, Map r) => panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('TOTAL BELANJA RESMI • $_year',style:const TextStyle(color:AppTheme.primary,fontWeight:FontWeight.bold)),
    const SizedBox(height:8),Text(money(s['totalBelanjaResmi']),style:const TextStyle(fontSize:28,fontWeight:FontWeight.bold,color:AppTheme.primary)),
    const Text('Dasar belanja untuk SHU jasa'),const Divider(),
    line('Belanja tercatat',s['totalBelanjaTercatat']),line('Sendiri (kasir)',s['totalBelanjaSendiri']),line('Anak (kasir)',s['totalBelanjaAnak']),line('Rekap manual',s['totalBelanjaManual']),
    const Text('Rekap manual tidak memiliki rincian pembeli. Ringkasan ini untuk seluruh tahun, bukan hasil filter.',style:TextStyle(fontSize:12)),
    if (r['konsisten'] != true) const Padding(padding:EdgeInsets.only(top:12),child:Text('Rekonsiliasi belum lengkap atau saldo resmi tidak tersedia. Muat ulang untuk memeriksa.',style:TextStyle(color:Colors.deepOrange))),
  ]));
  Widget chart(List monthly) {
    final max = monthly.fold<double>(1,(v,m){final n=(m['total'] as num).abs().toDouble();return n>v?n:v;});
    return panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Belanja bulanan',style:TextStyle(fontWeight:FontWeight.bold,fontSize:16)),const SizedBox(height:12),for(final m in monthly) Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[SizedBox(width:36,child:Text(months[m['bulan'] as int].substring(0,3))),Expanded(child:LinearProgressIndicator(value:(m['total'] as num).abs().toDouble()/max,color:AppTheme.primary)),const SizedBox(width:8),SizedBox(width:105,child:Text(money(m['total']),textAlign:TextAlign.right,style:const TextStyle(fontSize:12)))]))]));
  }
  Widget dropdown<T>(String label,T value,Map<T,String> options,ValueChanged<T> change) => Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label),DropdownButton<T>(isExpanded:true,value:value,items:options.entries.map((e)=>DropdownMenuItem<T>(value:e.key,child:Text(e.value))).toList(),onChanged:_loading?null:(v){if(v!=null){setState(()=>change(v));unawaited(_load());}})]);
  Widget filters() => panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[const Expanded(child:Text('Filter riwayat',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold))),TextButton(onPressed:_loading?null:(){setState((){_year=widget.member.tahunBuku;_month=0;_buyer='ALL';_source='ALL';});unawaited(_load());},child:const Text('Reset'))]),
    dropdown<int>('Tahun buku',_year,{for(final y in _years)y:'$y'},(v)=>_year=v),
    dropdown<int>('Bulan',_month,{for(int i=0;i<months.length;i++)i:months[i]},(v)=>_month=v),
    dropdown<String>('Jenis pembeli',_buyer,buyers,(v){_buyer=v;if(v=='MANUAL')_source='ALL';}),
    dropdown<String>('Lokasi kasir',_source,_buyer=='MANUAL'?{'ALL':'Semua lokasi'}:sources,(v)=>_source=v),
    if(_source!='ALL') const Text('Rekap manual tidak termasuk filter lokasi.',style:TextStyle(fontSize:12)),
  ]));
  Widget item(Map x) {
    final manual=x['jenisData']=='MANUAL';
    final date=manual?'Periode ${months[x['bulan'] as int]} ${x['tahunBuku']}':'${x['tanggal'] ?? ''}'.replaceFirst('T',' ');
    return panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text('${x['namaUnit'] ?? 'Belanja'}',style:const TextStyle(fontWeight:FontWeight.bold))),Text(money(x['nominal']),style:const TextStyle(fontWeight:FontWeight.bold,color:AppTheme.primary))]),const SizedBox(height:5),Text(date),Text(manual?'Rekap manual': '${buyers[x['jenisPembeli']]} • ${x['namaPembeli'] ?? ''}'),if(!manual) Text('Pembayaran: ${x['metodeBayar'] ?? '-'}'),if('${x['keterangan'] ?? ''}'.isNotEmpty)Text('${x['keterangan']}'),if('${x['noRef'] ?? ''}'.isNotEmpty)Text('Ref: ${x['noRef']}',style:const TextStyle(fontSize:11))]));
  }
  @override
  Widget build(BuildContext context) {
    if(_closing) return const Scaffold(body:SizedBox.shrink());
    final d=_data;
    return Scaffold(appBar:AppBar(title:const Text('Belanja Saya'),actions:[IconButton(onPressed:_loading?null:()=>unawaited(_load()),icon:const Icon(Icons.refresh),tooltip:'Muat ulang')]),body:RefreshIndicator(onRefresh:()=>_load(),child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
      if(d!=null)...[summary(d['summary'] as Map,d['reconciliation'] as Map),const SizedBox(height:12),chart(d['monthly'] as List),const SizedBox(height:12)],
      filters(),const SizedBox(height:12),
      if(d!=null) ...[panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[line('Subtotal hasil filter',(d['summary'] as Map)['totalHasilFilter']),Text('${_items.length} dari ${(d['pagination'] as Map)['totalItems']} riwayat ditampilkan')])),const SizedBox(height:12)],
      if(_error!=null) panel(Column(children:[Text(_error!),TextButton(onPressed:()=>unawaited(_load(append:_page>0)),child:const Text('Coba lagi'))])),
      if(!_loading && _error==null && d!=null && _items.isEmpty) const Padding(padding:EdgeInsets.all(16),child:Text('Tidak ada riwayat sesuai filter.')),
      for(final x in _items) Padding(padding:const EdgeInsets.only(bottom:8),child:item(x)),
      if(_loading) const Center(child:Padding(padding:EdgeInsets.all(16),child:CircularProgressIndicator())),
      if(_more && !_loading && _error==null) OutlinedButton(onPressed:()=>unawaited(_load(append:true)),child:const Text('Muat lebih banyak')),
    ])));
  }
}

import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../services/live_api_service.dart';

class ComplaintScreen extends StatefulWidget {
  const ComplaintScreen({super.key});
  @override
  State<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends State<ComplaintScreen> {
  final _identity = LiveApiService.sessionIdentity;
  final _subject = TextEditingController();
  final _description = TextEditingController();
  final _reply = TextEditingController();
  List<Map<String,dynamic>> _items = [], _categories = [];
  Map<String,dynamic>? _detail;
  String? _category, _error, _createId, _replyId;
  String? _createSignature, _replySignature;
  bool _busy = false, _more = false, _form = false;
  int _page = 0;
  bool get _valid => mounted && identical(_identity, LiveApiService.sessionIdentity);
  String _id() => List.generate(24, (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2,'0')).join();
  List<Map<String,dynamic>> _rows(Object? v) => (v as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
  String _text(Object? v) => v?.toString() ?? '';
  String _date(Object? v) { final d=DateTime.tryParse(_text(v))?.toLocal(); return d==null?'': '${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}'; }
  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _subject.dispose(); _description.dispose(); _reply.dispose(); super.dispose(); }
  Future<void> _run(Future<void> Function() task) async {
    if (_busy || !_valid) return;
    setState(() { _busy=true; _error=null; });
    try { await task(); }
    on LiveApiException catch(e) {
      if (!_valid) return;
      if (e.sessionInvalid) {
        LiveApiService.logout();
        if (!mounted) return;
        Navigator.of(context).popUntil((r)=>r.isFirst);
        return;
      }
      setState(()=>_error='Permintaan gagal (${e.code}). Coba lagi dengan isi yang sama.');
    } catch (_) { if (_valid) setState(()=>_error='Koneksi atau respons bermasalah. Coba lagi dengan isi yang sama.'); }
    finally { if (_valid) setState(()=>_busy=false); }
  }
  Future<void> _fetchList(int page) async {
    final d=await LiveApiService.complaint('list', {'page':page});
    if (!_valid) return;
    final rows=_rows(d['items']);
    setState(() { if(page==1) _items=[]; final ids=_items.map((r)=>r['complaintId']).toSet(); _items.addAll(rows.where((r)=>ids.add(r['complaintId']))); _page=page; _more=d['hasMore']==true; });
  }
  Future<void> _load({bool append=false}) => _run(()=>_fetchList(append?_page+1:1));
  Future<void> _new() => _run(() async {
    final d=await LiveApiService.complaint('categories', {});
    if (!_valid) return;
    setState(() { _categories=_rows(d['items']); if (!_categories.any((r)=>r['categoryId']==_category)) _category=null; _form=true; });
  });
  Future<void> _open(String id) => _run(()=>_fetchDetail(id));
  Future<void> _fetchDetail(String id) async {
    final d=await LiveApiService.complaint('detail', {'complaintId':id});
    if (_valid) setState(()=>_detail=d);
  }
  Future<void> _send() async {
    final subject=_subject.text.trim(), description=_description.text.trim();
    if (_category==null || subject.length<3 || subject.length>120 || description.length<10 || description.length>3000) { setState(()=>_error='Pilih kategori, judul 3–120 karakter dan isi 10–3000 karakter.'); return; }
    final signature='$_category\u0000$subject\u0000$description';
    if (_createSignature!=signature) { _createId=_id(); _createSignature=signature; }
    await _run(() async {
      final d=await LiveApiService.complaint('create', {'categoryId':_category,'subject':subject,'description':description,'clientRequestId':_createId});
      if (!_valid) return;
      setState(() { _form=false; _subject.clear(); _description.clear(); _createId=null; _createSignature=null; });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Pengaduan berhasil dikirim.')));
      await _fetchDetail(_text(d['complaintId']));
    });
  }
  Future<void> _sendReply(String id) async {
    final message=_reply.text.trim();
    if(message.isEmpty || message.length>3000) {setState(()=>_error='Isi tanggapan 1–3000 karakter.');return;}
    final signature='$id\u0000$message';
    if (_replySignature!=signature) { _replyId=_id(); _replySignature=signature; }
    await _run(() async {
      await LiveApiService.complaint('reply', {'complaintId':id,'message':message,'clientRequestId':_replyId});
      if (!_valid) return;
      _reply.clear(); _replyId=null; _replySignature=null;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Tanggapan berhasil dikirim.')));
      await _fetchDetail(id);
    });
  }
  void _back() { if (_busy) return; if (_form || _detail!=null) {setState(() {_form=false; _detail=null; _error=null;}); _load();} else {Navigator.of(context).pop();} }
  @override
  Widget build(BuildContext context) {
    final detail=_detail;
    final c=detail==null?null:Map<String,dynamic>.from(detail['complaint'] as Map);
    return Scaffold(appBar:AppBar(title:Text(_form?'Pengaduan Baru':c!=null?'Detail Pengaduan':'Pengaduan Anggota'),leading:IconButton(icon:const Icon(Icons.arrow_back),onPressed:_busy?null:_back),actions:[IconButton(icon:const Icon(Icons.refresh),onPressed:_busy?null:()=>_form?_new():c!=null?_open(_text(c['complaintId'])):_load())]),body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:[
      if (_busy) const LinearProgressIndicator(),
      if (_error!=null) Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Text(_error!,style:const TextStyle(color:Colors.red))),
      if (_form) ...[
        const Text('Pengaduan hanya dapat dilihat oleh Anda dan pengurus berwenang. Jangan sertakan PIN atau kata sandi.'),
        const SizedBox(height:12),
        DropdownButton<String>(isExpanded:true,hint:const Text('Pilih kategori'),value:_category,items:_categories.map((r)=>DropdownMenuItem<String>(value:_text(r['categoryId']),child:Text(_text(r['categoryName'])))).toList(),onChanged:_busy?null:(v)=>setState(()=>_category=v)),
        TextField(controller:_subject,enabled:!_busy,maxLength:120,decoration:const InputDecoration(labelText:'Judul')),
        TextField(controller:_description,enabled:!_busy,maxLength:3000,minLines:4,maxLines:8,decoration:const InputDecoration(labelText:'Isi pengaduan')),
        FilledButton(onPressed:_busy?null:_send,child:const Text('Kirim Pengaduan')),
      ] else if(c!=null) ...[
        Text(_text(c['subject']),style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
        Text(_text(c['complaintId'])), Text('${_date(c['createdAt'])} • ${_text(c['status'])}'),const Divider(),SelectableText(_text(c['description'])),const Divider(),
        const Text('Riwayat status',style:TextStyle(fontWeight:FontWeight.bold)),
        for(final r in _rows(detail!['history'])) ListTile(title:Text(_text(r['newStatus'])),subtitle:Text(_date(r['createdAt']))),
        const Divider(),const Text('Percakapan',style:TextStyle(fontWeight:FontWeight.bold)),
        for(final r in _rows(detail['messages'])) Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${r['actorType']=='MEMBER'?'Anda':'Pengurus'} • ${_date(r['createdAt'])}'),SelectableText(_text(r['message']))]))),
        if (const ['DIAJUKAN','DIVERIFIKASI','DIPROSES','SELESAI'].contains(c['status'])) ...[
          TextField(controller:_reply,enabled:!_busy,maxLength:3000,minLines:2,maxLines:5,decoration:const InputDecoration(labelText:'Tanggapan lanjutan')),
          FilledButton(onPressed:_busy?null:()=>_sendReply(_text(c['complaintId'])),child:const Text('Kirim Tanggapan')),
        ] else const Text('Pengaduan tidak menerima tanggapan.'),
      ] else ...[
        FilledButton.icon(onPressed:_busy?null:_new,icon:const Icon(Icons.add),label:const Text('Buat Pengaduan')),
        const SizedBox(height:12),
        if (!_busy && _error==null && _items.isEmpty) const Text('Belum ada pengaduan.'),
        for(final r in _items) Card(child:ListTile(title:Text(_text(r['subject'])),subtitle:Text('${_text(r['status'])} • ${_date(r['updatedAt'])}'),trailing:const Icon(Icons.chevron_right),onTap:_busy?null:()=>_open(_text(r['complaintId'])))),
        if (_more) OutlinedButton(onPressed:_busy?null:()=>_load(append:true),child:const Text('Muat lainnya')),
      ]
    ])));
  }
}

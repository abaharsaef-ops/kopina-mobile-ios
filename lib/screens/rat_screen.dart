import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/member_model.dart';
import '../services/live_api_service.dart';

class RatScreen extends StatefulWidget {
  final MemberModel member;
  const RatScreen({super.key, required this.member});
  @override
  State<RatScreen> createState() => _RatScreenState();
}

class _RatScreenState extends State<RatScreen> {
  final _identity = LiveApiService.sessionIdentity;
  final _subject = TextEditingController();
  final _description = TextEditingController();
  final _random = Random.secure();
  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _detail;
  String? _ratId, _section, _error, _notice, _requestId, _signature;
  bool _busy = false, _more = false;
  int _page = 0;
  bool get _valid => mounted && identical(_identity, LiveApiService.sessionIdentity);
  String _text(Object? v) => v?.toString() ?? '';
  Map<String,dynamic> _map(Object? v) => v is Map ? Map<String,dynamic>.from(v) : {};
  List<Map<String,dynamic>> _rows(Object? v) => (v as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
  String _date(Object? v) {
    final d=DateTime.tryParse(_text(v))?.toLocal();
    return d==null?'Belum ditetapkan':'${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';
  }
  String _status(Object? v) => const {'PUBLISHED':'Diterbitkan','ONGOING':'Berlangsung','COMPLETED':'Selesai','ARCHIVED':'Arsip','HADIR':'Hadir','TIDAK_HADIR':'Tidak hadir','BELUM_PASTI':'Belum pasti' }[_text(v)] ?? _text(v);
  @override
  void initState(){super.initState();_load();}
  @override
  void dispose(){_subject.dispose();_description.dispose();super.dispose();}
  Future<void> _run(Future<void> Function() task) async {
    if(_busy || !_valid)return;
    setState((){_busy=true;_error=null;_notice=null;});
    try{await task();} on LiveApiException catch(e){
      if(!_valid)return;
      if(e.sessionInvalid){LiveApiService.logout();if(!mounted)return;Navigator.of(context).popUntil((r)=>r.isFirst);return;}
      setState((){_error='Permintaan ditolak (${e.code}).';if(e.code=='FORBIDDEN'){_detail=null;_ratId=null;_section=null;_items=[];_page=0;_more=false;}});
    }catch(_){if(_valid)setState(()=>_error='Koneksi atau respons bermasalah. Silakan coba lagi.');}
    finally{if(_valid)setState(()=>_busy=false);}
  }
  Future<void> _fetchPage(String action,int page,{String? id}) async {
    final d=await LiveApiService.rat(action,{'page':page,'ratId':?id});
    if(!_valid)return;
    final rows=_rows(d['items']);
    setState((){if(page==1)_items=[];_items.addAll(rows);_page=page;_more=d['hasMore']==true;});
  }
  Future<void> _load()=>_run(()=>_fetchPage('list',1));
  Future<void> _fetchDetail(String id) async {
    final d=await LiveApiService.rat('detail',{'ratId':id});
    if(_valid)setState((){_detail=d;_ratId=id;_section=null;_items=[];_page=0;_more=false;});
  }
  Future<void> _open(String id)=>_run(() async {
    if(_ratId!=id){_subject.clear();_description.clear();_signature=null;_requestId=null;}
    await _fetchDetail(id);
  });
  Future<void> _openSection(String action)=>_run(() async {
    final id=_ratId!;
    await _fetchPage(action,1,id:id);
    if(_valid)setState(()=>_section=action);
  });
  Future<void> _rsvp(String status)=>_run(() async {
    final id=_ratId!;
    await LiveApiService.rat('rsvp',{'ratId':id,'status':status});
    if(!_valid)return;
    setState(()=>_notice='Konfirmasi kehadiran tersimpan.');
    await _fetchDetail(id);
  });
  Future<void> _send() async {
    final id=_ratId, subject=_subject.text.trim(),description=_description.text.trim();
    if(id==null || subject.length<3 || subject.length>120 || description.length<10 || description.length>3000){setState(()=>_error='Judul 3–120 karakter dan isi 10–3000 karakter.');return;}
    final signature='$id\u0000$subject\u0000$description';
    if(_signature!=signature){_signature=signature;_requestId=List.generate(24,(_)=>_random.nextInt(256).toRadixString(16).padLeft(2,'0')).join();}
    await _run(() async {
      await LiveApiService.rat('proposal_create',{'ratId':id,'subject':subject,'description':description,'clientRequestId':_requestId});
      if(!_valid)return;
      setState((){_subject.clear();_description.clear();_signature=null;_requestId=null;_notice='Usulan berhasil dikirim.';});
      await _fetchPage('proposals',1,id:id);
    });
  }
  void _back(){if(_busy)return; if(_section!=null){_open(_ratId!);}else if(_detail!=null){setState((){_detail=null;_ratId=null;_items=[];_more=false;_page=0;});_load();}else{Navigator.of(context).pop();}}
  void _refresh(){if(_section!=null){_openSection(_section!);}else if(_ratId!=null){_open(_ratId!);}else{_load();}}
  Widget _panel(List<Widget> children)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:children)));
  Widget _heading(String s)=>Padding(padding:const EdgeInsets.only(bottom:8),child:Text(s,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)));
  Widget _line(String label,Object? value)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Text('$label: ${_text(value).isEmpty?"—":_text(value)}'));
  Widget _button(String title,VoidCallback callback)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:OutlinedButton(onPressed:_busy?null:callback,child:Text(title)));
  @override
  Widget build(BuildContext context){
    if(!_valid)return const Scaffold(body:Center(child:Text('Sesi telah berakhir.')));
    final d=_detail, meeting=_map(d?['meeting']), attendance=_map(d?['attendance']);
    return Scaffold(appBar:AppBar(title:const Text('RAT KOPINA'),leading:IconButton(icon:const Icon(Icons.arrow_back),onPressed:_busy?null:_back),actions:[IconButton(icon:const Icon(Icons.refresh),onPressed:_busy?null:_refresh)]),body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:[
      if(_busy)const LinearProgressIndicator(),
      if(_error!=null)Text(_error!,style:const TextStyle(color:Colors.red)),
      if(_notice!=null)Text(_notice!,style:const TextStyle(color:Colors.green)),
      if(d==null)...[
        _heading('RAT dan Arsip'),
        if(_items.isEmpty&&!_busy&&_error==null)const Text('Belum ada undangan RAT yang tersedia.'),
        for(final r in _items)_panel([_heading(_text(r['Title'])),_line('Tahun buku',r['TahunBuku']),_line('Status',_status(r['Status'])),_line('Jadwal',_date(r['StartAt'])),_button('Buka detail',()=>_open(_text(r['RatID'])))]),
      ]else if(_section==null)...[
        _panel([_heading(_text(meeting['Title'])),_line('Tahun buku',meeting['TahunBuku']),_line('Status',_status(meeting['Status'])),_line('Mulai',_date(meeting['StartAt'])),_line('Selesai',_date(meeting['EndAt'])),_line('Lokasi',meeting['Location']),_line('Jenis rapat',meeting['MeetingType']),if(_text(meeting['MeetingLink']).isNotEmpty)_line('Tautan rapat',meeting['MeetingLink']),Text(_text(meeting['Description']))]),
        _panel([_heading('Undangan dan Kehadiran'),_line('Undangan',_map(d['invitation'])['InvitationStatus']),_line('Konfirmasi',_status(attendance['RSVPStatus'])),_line('Kehadiran aktual',attendance['AttendanceStatus']),_line('Batas konfirmasi',_date(meeting['RSVPDeadline'])),if(d['canRSVP']==true)Wrap(spacing:8,children:[for(final s in ['HADIR','TIDAK_HADIR','BELUM_PASTI'])_button(_status(s),()=>_rsvp(s))])else const Text('Konfirmasi kehadiran ditutup.')]),
        _panel([_heading('Agenda Rapat'),if(_rows(d['agenda']).isEmpty)const Text('Agenda belum diterbitkan.'),for(final a in _rows(d['agenda']))...[_line(_date(a['StartAt']),a['Title']),Text(_text(a['Description'])),_line('Pemateri',a['Presenter']),const Divider()]]),
        _button('Dokumen RAT',()=>_openSection('documents')),_button('Usulan Anggota',()=>_openSection('proposals')),_button('Keputusan RAT',()=>_openSection('decisions')),
      ]else...[
        _heading(const {'documents':'Dokumen RAT','proposals':'Usulan Saya','decisions':'Keputusan RAT'}[_section]??''),
        if(_section=='documents')const Text('Daftar dokumen resmi. Unduhan belum tersedia.'),
        if(_section=='proposals'&&d['canPropose']==true)_panel([_heading('Kirim usulan'),_line('Batas usulan',_date(meeting['ProposalDeadline'])),TextField(controller:_subject,enabled:!_busy,maxLength:120,decoration:const InputDecoration(labelText:'Judul')),TextField(controller:_description,enabled:!_busy,maxLength:3000,maxLines:4,decoration:const InputDecoration(labelText:'Isi usulan')), _button('Kirim usulan',_send)]),
        if(_items.isEmpty&&!_busy&&_error==null)const Text('Belum ada data.'),
        for(final r in _items)_panel([_heading(_text(r['Title']??r['Subject'])),if(_section=='documents')...[_line('Jenis',r['DocumentType']),_line('Versi',r['Version']),Text(_text(r['Description']))],if(_section=='decisions')...[_line('Nomor',r['DecisionNumber']),Text(_text(r['DecisionText']))],if(_section=='proposals')...[Text(_text(r['Description'])),_line('Status',r['Status']),_line('Tanggapan pengurus',r['AdminResponse'])]]),
      ],
      if(_more)_button('Muat berikutnya',()=>_run(()=>_fetchPage(_section??'list',_page+1,id:_section==null?null:_ratId))),
    ])));
  }
}

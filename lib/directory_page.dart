import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'directory.dart';

class DirectoryPage extends StatefulWidget {
  final String category,title,description;
  final int index;
  final bool english;
  final SharedPreferences prefs;
  const DirectoryPage({super.key,required this.category,required this.title,required this.description,required this.index,required this.english,required this.prefs});
  @override State<DirectoryPage> createState()=>_DirectoryPageState();
}
class _DirectoryPageState extends State<DirectoryPage> {
  String query='';
  late final bool connected=Firebase.apps.isNotEmpty;
  late final Stream<DocumentSnapshot<Map<String,dynamic>>>? status=connected?FirebaseFirestore.instance.collection('directoryConfig').doc('status').snapshots(includeMetadataChanges:true):null;
  late final Stream<QuerySnapshot<Map<String,dynamic>>>? listings=connected?FirebaseFirestore.instance.collection('listings').where('category',isEqualTo:widget.category).where('published',isEqualTo:true).snapshots(includeMetadataChanges:true):null;
  late bool initialized=widget.prefs.getBool('directoryInitialized')??false;
  String t(String bn,String en)=>widget.english?en:bn;
  String value(Map<String,dynamic> row,String field)=>(row[field+(widget.english?'En':'Bn')]??row[field+'Bn']??'').toString();
  Future<void> source(String raw) async {
    final uri=Uri.tryParse(raw);
    if(uri==null||uri.scheme!='https'||uri.host.isEmpty)return;
    try{if(await launchUrl(uri,mode:LaunchMode.externalApplication))return;}catch(_){}
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('লিংক খোলা যায়নি।','Could not open link.'))));
  }
  void details(Map<String,dynamic> row) {
    Navigator.of(context).push(MaterialPageRoute(builder:(ctx)=>Scaffold(appBar:AppBar(title:Text(widget.title)),body:ListView(padding:const EdgeInsets.all(24),children:[
      Text(value(row,'title'),style:Theme.of(ctx).textTheme.headlineMedium),
      const SizedBox(height:16),SelectableText(value(row,'description')),
      const SizedBox(height:24),
      if(row['checkedOn']!=null)Text(t('তথ্যসূত্র পর্যালোচনার তারিখ: ','Source reviewed: ')+row['checkedOn'].toString()),
      if((row['sourceUrl']??'').toString().startsWith('https://'))...[
        const SizedBox(height:12),OutlinedButton.icon(onPressed:()=>source(row['sourceUrl'].toString()),icon:const Icon(Icons.open_in_new),label:Text(t('মূল তথ্যসূত্র','Original source'))),
        SelectableText(row['sourceUrl'].toString(),style:Theme.of(ctx).textTheme.bodySmall)
      ]
    ]))));
  }
  Widget render(List<Map<String,dynamic>> rows,String notice){
    final q=query.trim().toLowerCase();
    final filtered=rows.where(DirectoryData.visible).where((r)=>q.isEmpty||['titleBn','titleEn','descriptionBn','descriptionEn'].any((k)=>(r[k]??'').toString().toLowerCase().contains(q))).toList();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      if(notice.isNotEmpty)Padding(padding:const EdgeInsets.only(bottom:16),child:Text(notice,style:Theme.of(context).textTheme.bodySmall)),
      Text('${filtered.length} '+t('টি তথ্য','listings'),style:Theme.of(context).textTheme.labelLarge),
      const SizedBox(height:8),
      if(filtered.isEmpty)Text(t('কোনো প্রকাশিত তথ্য পাওয়া যায়নি।','No published listings found.')),
      ...filtered.map((r)=>Column(children:[const Divider(height:1),ListTile(contentPadding:EdgeInsets.zero,title:Text(value(r,'title')),subtitle:Text(value(r,'description'),maxLines:2,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:()=>details(r))]))
    ]);
  }
  Widget online(List<Map<String,dynamic>> local)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:status,builder:(context,config){
    if(config.data?.data()?['initialized']==true&&!initialized){
      initialized=true;
      widget.prefs.setBool('directoryInitialized',true);
    }
    return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:listings,builder:(context,live){
      final fallback=t('সংরক্ষিত তথ্য • বর্তমান অবস্থা উৎস থেকে যাচাই করুন।','Bundled information • confirm current status with the source.');
      if(live.hasError||!live.hasData)return initialized?render([],t('লাইভ তথ্য আপাতত পাওয়া যাচ্ছে না।','Live directory temporarily unavailable.')):render(local,fallback);
      final remote=live.data!.docs.map((d)=>{'id':d.id,...d.data()}).toList();
      final cached=live.data!.metadata.isFromCache;
      if(initialized)return render(remote,cached?t('অফলাইন ক্যাশ • তথ্য পুরোনো হতে পারে।','Cached directory • information may be outdated.'):'');
      final merged=<String,Map<String,dynamic>>{for(final r in local)r['id'].toString():r,for(final r in remote)r['id'].toString():r};
      return render(merged.values.toList(),fallback);
    });
  });
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.title)),body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[
    Text('${widget.index.toString().padLeft(2,'0')} / DIRECTORY',style:GoogleFonts.manrope(fontSize:12,fontWeight:FontWeight.w700,color:Theme.of(context).colorScheme.primary)),
    const SizedBox(height:16),Text(widget.title,style:Theme.of(context).textTheme.headlineMedium),const SizedBox(height:8),Text(widget.description),const SizedBox(height:24),
    TextField(onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:t('তথ্য খুঁজুন','Search listings'),border:const OutlineInputBorder())),
    const SizedBox(height:20),FutureBuilder<List<Map<String,dynamic>>>(future:DirectoryData.seed,builder:(context,seed){
      if(!seed.hasData&&!seed.hasError)return const Center(child:CircularProgressIndicator());
      final local=DirectoryData.local(seed.data??[],widget.category);
      return connected?online(local):render(local,t('সংরক্ষিত তথ্য • বর্তমান অবস্থা যাচাই করুন।','Bundled directory • verify current information.'));
    })
  ])));
}

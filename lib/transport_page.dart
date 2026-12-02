import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'premium_theme.dart';
import 'transport_data.dart';

const transportIcons=<String,IconData>{'local_bus':Icons.directions_bus_outlined,'interdistrict_bus':Icons.airport_shuttle_outlined,'cng':Icons.electric_rickshaw_outlined,'auto':Icons.electric_rickshaw_outlined,'leguna':Icons.airport_shuttle_outlined,'easybike':Icons.directions_transit_outlined,'motorcycle':Icons.two_wheeler_outlined,'microbus':Icons.airport_shuttle_outlined,'car':Icons.directions_car_outlined,'truck':Icons.local_shipping_outlined,'school':Icons.school_outlined,'other':Icons.route_outlined};
Future<void> openTransport(BuildContext context,Uri uri)async{
 try{if(await launchUrl(uri,mode:LaunchMode.externalApplication))return;}catch(_){}
 if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('লিংক খোলা যায়নি / Unable to open')));
}
class TransportPage extends StatefulWidget{
 final bool english;
 final SharedPreferences prefs;
 const TransportPage({super.key,required this.english,required this.prefs});
 @override State<TransportPage> createState()=>_TransportPageState();
}
class _TransportPageState extends State<TransportPage>{
 late final seed=TransportData.seed;
 late final bool connected=Firebase.apps.isNotEmpty;
 late final Stream<DocumentSnapshot<Map<String,dynamic>>>? marker=connected?FirebaseFirestore.instance.collection('transportConfig').doc('v1').snapshots(includeMetadataChanges:true):null;
 late final Stream<QuerySnapshot<Map<String,dynamic>>>? live=connected?FirebaseFirestore.instance.collection('transportDirectory').where('published',isEqualTo:true).where('active',isEqualTo:true).snapshots(includeMetadataChanges:true):null;
 final queryController=TextEditingController();
 String from='',to='',mode='',query='',type='route';
 bool unknownOnly=false;
 int limit=30;
 List<Map<String,dynamic>>? lastLive;
 String t(String bn,String en)=>widget.english?en:bn;
 @override void dispose(){queryController.dispose();super.dispose();}
 void reset(){setState((){from='';to='';mode='';query='';unknownOnly=false;limit=30;queryController.clear();});}
 Future<void> refresh()async{if(!connected)return;try{await FirebaseFirestore.instance.collection('transportDirectory').where('published',isEqualTo:true).where('active',isEqualTo:true).get(const GetOptions(source:Source.server));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('লাইভ তথ্য পাওয়া যায়নি','Live data unavailable'))));}}
 Widget selector(String value,String label,Map<String,String> options,ValueChanged<String?> change)=>DropdownButtonFormField<String>(key:ValueKey(label+value),initialValue:options.containsKey(value)?value:'',isExpanded:true,decoration:InputDecoration(labelText:label),items:[DropdownMenuItem(value:'',child:Text(t('সব','All'))),for(final e in options.entries)DropdownMenuItem(value:e.key,child:Text(e.value,overflow:TextOverflow.ellipsis))],onChanged:change);
 Widget modeGrid(List<Map<String,dynamic>> rows)=>LayoutBuilder(builder:(context,b){
  final width=(b.maxWidth-10)/2;
  return Wrap(spacing:10,children:[for(final e in transportModes.entries)SizedBox(width:width,child:Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>setState((){mode=mode==e.key?'':e.key;limit=30;}),child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[
   Icon(transportIcons[e.key]??Icons.route,color:Theme.of(context).colorScheme.primary,size:25),const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(e.value[widget.english?1:0],style:Theme.of(context).textTheme.titleSmall),Text('${rows.where((r)=>r['mode']==e.key&&r['recordType']==type).length} '+t('টি তথ্য','records'),style:Theme.of(context).textTheme.bodySmall)])),if(mode==e.key)const Icon(Icons.check,size:16)
  ])))) )]);
 });
 Widget card(Map<String,dynamic> r){
  final cs=Theme.of(context).colorScheme,isRoute=r['recordType']=='route',fareKnown=r['fareMin']!=null;
  return Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>TransportDetails(row:r,english:widget.english))),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Row(children:[Container(width:44,height:44,decoration:BoxDecoration(color:cs.primaryContainer,borderRadius:BorderRadius.circular(12)),child:Icon(transportIcons[r['mode']]??Icons.route,color:cs.onPrimaryContainer)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(modeLabel(tv(r,'mode'),widget.english),style:Theme.of(context).textTheme.labelMedium),Text(transportLabel(r,'title',widget.english),style:Theme.of(context).textTheme.titleMedium)])),const Icon(Icons.chevron_right)]),
   const SizedBox(height:10),
   if(isRoute)Wrap(spacing:18,runSpacing:4,children:[Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t('প্রতি জন / একমুখী','Per person / one way'),style:Theme.of(context).textTheme.bodySmall),Text(transportFare(r,widget.english),style:Theme.of(context).textTheme.titleLarge?.copyWith(color:cs.primary))]),Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t('সময়','Travel time'),style:Theme.of(context).textTheme.bodySmall),Text(tv(r,'travelTime').isEmpty?t('তথ্য নেই','Unknown'):tv(r,'travelTime'))])]),
   if(isRoute&&fareKnown)Text(t('ভাড়ার যাচাই: ','Fare status: ')+transportStatus(tv(r,'fareStatus'),widget.english),style:Theme.of(context).textTheme.bodySmall),
   if(!isRoute&&transportLabel(r,'location',widget.english).isNotEmpty)Text(transportLabel(r,'location',widget.english)),
   Text(t('রেকর্ড: ','Record: ')+transportStatus(tv(r,'verification'),widget.english),style:Theme.of(context).textTheme.bodySmall),
   if(tv(r,'sourceType').isNotEmpty)Text(tv(r,'sourceType')+' · '+tv(r,'checkedOn'),style:Theme.of(context).textTheme.bodySmall),
  ]))));
 }
 Widget render(List<Map<String,dynamic>> records,String notice){
  final rows=records.where(transportVisible).toList();
  final starts=<String,String>{},ends=<String,String>{};
  for(final r in rows.where((r)=>r['recordType']=='route')){starts[tv(r,'fromEn')]=transportLabel(r,'from',widget.english);ends[tv(r,'toEn')]=transportLabel(r,'to',widget.english);}
  final result=rows.where((r)=>transportMatches(r,type:type,query:query,from:type=='route'?from:'',to:type=='route'?to:'',mode:mode)&&(!unknownOnly||r['fareMin']==null)).toList();
  return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text(notice,style:Theme.of(context).textTheme.bodySmall),
   const SizedBox(height:10),
   SegmentedButton<String>(segments:[ButtonSegment(value:'route',label:Text(t('রুট ও ভাড়া','Routes & fares')),icon:const Icon(Icons.route)),ButtonSegment(value:'operator',label:Text(t('কাউন্টার','Operators')),icon:const Icon(Icons.storefront_outlined))],selected:{type},onSelectionChanged:(v){setState(()=>type=v.first);reset();}),
   const SizedBox(height:14),
   if(type=='route')...[
    Text(t('রুট খুঁজুন','Route finder'),style:Theme.of(context).textTheme.titleLarge),
    const SizedBox(height:8),
    selector(from,t('যাত্রা শুরু','From'),starts,(v)=>setState((){from=v??'';limit=30;})),
    const SizedBox(height:10),selector(to,t('গন্তব্য','To'),ends,(v)=>setState((){to=v??'';limit=30;})),
    const SizedBox(height:8),
    Text(t('শুধু তালিকাভুক্ত সরাসরি রুট; বিপরীত রুট বা ভাড়া অনুমান করা হয় না।','Listed direct routes only; no inferred return route or fare.'),style:Theme.of(context).textTheme.bodySmall)
   ],
   const SizedBox(height:12),TextField(controller:queryController,decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:t('বাংলা / ইংরেজিতে খুঁজুন','Search Bengali / English')),onChanged:(v)=>setState((){query=v;limit=30;})),
   const SizedBox(height:12),selector(mode,t('পরিবহনের ধরন','Transport type'),{for(final e in transportModes.entries)e.key:e.value[widget.english?1:0]},(v)=>setState((){mode=v??'';limit=30;})),
   if(type=='route')FilterChip(label:Text(t('অজানা ভাড়া','Missing fares')),selected:unknownOnly,onSelected:(v)=>setState(()=>unknownOnly=v)),
   if(from.isEmpty&&to.isEmpty&&query.isEmpty&&mode.isEmpty)...[const SizedBox(height:12),Text(t('পরিবহন বিভাগ','Transport categories'),style:Theme.of(context).textTheme.titleLarge),modeGrid(rows)],
   Row(children:[Expanded(child:Text('${result.length} '+t('টি তথ্য','records'),style:Theme.of(context).textTheme.titleMedium)),TextButton(onPressed:reset,child:Text(t('রিসেট','Reset')))]),
   if(result.isEmpty)Card(child:Padding(padding:const EdgeInsets.all(20),child:Column(children:[const Icon(Icons.search_off,size:32),const SizedBox(height:8),Text(t('তথ্য পাওয়া যায়নি।','No matching information found.')),Text(t('এর অর্থ পরিবহনটি বন্ধ বা অনুপস্থিত, তা নয়।','This does not prove the service is unavailable.')),TextButton(onPressed:reset,child:Text(t('ফিল্টার মুছুন','Clear filters')))]))),
   for(final r in result.take(limit))card(r),
   if(result.length>limit)TextButton(onPressed:()=>setState(()=>limit+=30),child:Text(t('আরও দেখুন','Show more')))
  ]);
 }
 Widget dataView(List<Map<String,dynamic>> local){
  final cached=TransportData.cache(widget.prefs);
  final migrated=widget.prefs.getBool('transport-migrated')==true;
  final offline=t('অফলাইন / সংরক্ষিত তথ্য · ','Offline / saved data · ')+(widget.prefs.getString('transport-cache-date')??'2026-12-02');
  if(!connected)return render(cached??local,offline);
  return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:marker,builder:(context,m){
   final authoritative=migrated||m.data?.exists==true;
   if(m.data?.exists==true&&!m.data!.metadata.isFromCache)widget.prefs.setBool('transport-migrated',true);
   return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:live,builder:(context,s){
    if(s.hasError||!s.hasData)return render(lastLive??cached??local,offline);
    final remote=s.data!.docs.map((d)=>{'id':d.id,...d.data()}).toList();
    if(authoritative&&!s.data!.metadata.isFromCache){
     lastLive=remote;if(s.data!.docChanges.isNotEmpty||cached==null)TransportData.save(widget.prefs,remote).catchError((_){});
     return render(remote,t('লাইভ ডিরেক্টরি · ভাড়া ও সময় যাত্রার আগে নিশ্চিত করুন।','Live directory · confirm fares and service before travel.'));
    }
    if(authoritative)return render(lastLive??cached??remote,offline);
    return render(<String,Map<String,dynamic>>{for(final r in local)tv(r,'id'):r,for(final r in remote)tv(r,'id'):r}.values.toList(),t('সংযুক্ত রেফারেন্স তথ্য · লাইভ যাচাই নয়।','Bundled reference data · not live verification.'));
   });
  });
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('যাতায়াত ও পরিবহন','Transport & routes'))),body:SafeArea(child:RefreshIndicator(onRefresh:refresh,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(20),children:[
  Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:forest,borderRadius:BorderRadius.circular(20)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.directions_bus_outlined,color:gold,size:30),const SizedBox(height:12),Text(t('মিরসরাই যাতায়াত','Mirsarai transport'),style:const TextStyle(fontSize:28,color:Colors.white,fontWeight:FontWeight.w700)),Text(t('রুট, স্থানীয় ভাড়া ও কাউন্টার তথ্য','Routes, locally reported fares and counter information'),style:const TextStyle(color:Colors.white70))])),
  const SizedBox(height:12),Text(t('ব্যবহারকারীর দেওয়া ভাড়া নিশ্চিত মূল্যতালিকা নয়। সময়সূচি ও সেবা বদলাতে পারে।','User-reported fares are not official price lists. Schedules and services may change.')),
  const SizedBox(height:12),FutureBuilder<List<Map<String,dynamic>>>(future:seed,builder:(context,s){if(s.hasError)return Text(t('তথ্য লোড হয়নি','Directory unavailable'));if(!s.hasData)return const DirectorySkeleton();return dataView(s.data!);})
 ]))));
 }
}
class TransportDetails extends StatelessWidget{
 final Map<String,dynamic> row;
 final bool english;
 const TransportDetails({super.key,required this.row,required this.english});
 String t(String bn,String en)=>english?en:bn;
 Widget field(BuildContext context,String label,String value)=>Padding(padding:const EdgeInsets.only(bottom:12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:Theme.of(context).textTheme.labelMedium),Text(value.isEmpty?t('তথ্য নেই','Unknown'):value)]));
 Future<void> report(BuildContext context)async{
  final u=Firebase.apps.isEmpty?null:FirebaseAuth.instance.currentUser;
  if(u==null||!u.emailVerified){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('যাচাইকৃত অ্যাকাউন্টে লগইন করুন','Sign in with a verified email'))));return;}
  final reason=await showDialog<String>(context:context,builder:(ctx)=>SimpleDialog(title:Text(t('ভুল তথ্য রিপোর্ট','Report a correction')),children:[for(final r in transportReportReasons)SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,r),child:Text(r))]));
  if(reason==null||!context.mounted)return;
  try{await FirebaseFirestore.instance.collection('transportReports').doc('${u.uid}_${tv(row,'id')}').set({'uid':u.uid,'recordId':tv(row,'id'),'reason':reason,'status':'pending','createdAt':FieldValue.serverTimestamp()});if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('পর্যালোচনার জন্য পাঠানো হয়েছে','Sent for review'))));}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('পাঠানো যায়নি; আগে রিপোর্ট করা হয়েছে বা লাইভ সংযোগ নেই।','Could not send; already reported or live service unavailable.'))));}
 }
 @override Widget build(BuildContext context){
  final phone=transportPhone(row),map=transportMap(row),route=row['recordType']=='route';
  return Scaffold(appBar:AppBar(title:Text(t('পরিবহনের বিস্তারিত','Transport details'))),body:ListView(padding:const EdgeInsets.all(20),children:[
   Text(transportLabel(row,'title',english),style:Theme.of(context).textTheme.headlineMedium),Text(modeLabel(tv(row,'mode'),english)),const SizedBox(height:12),
   if(route)Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t('জনপ্রতি একমুখী ভাড়া','One-way fare per person')),Text(transportFare(row,english),style:Theme.of(context).textTheme.headlineMedium),Text(transportStatus(tv(row,'fareStatus'),english)),if(tv(row,'fareSource').isNotEmpty)Text(tv(row,'fareSource')),if(tv(row,'fareDate').isNotEmpty)Text(tv(row,'fareDate'))]))),
   const SizedBox(height:12),
   field(context,t('রেকর্ড যাচাই','Record verification'),transportStatus(tv(row,'verification'),english)),
   if(route)...[field(context,t('শুরু','Starting point'),transportLabel(row,'from',english)),field(context,t('গন্তব্য','Destination'),transportLabel(row,'to',english)),field(context,t('মধ্যবর্তী স্টপ','Intermediate stops'),tv(row,'stops')),field(context,t('দূরত্ব','Distance'),tv(row,'distance')),field(context,t('যাত্রার সময়','Travel time'),tv(row,'travelTime'))],
   field(context,t('পরিবহন প্রতিষ্ঠান','Operator'),tv(row,'operator')),field(context,t('কাউন্টার / অবস্থান','Counter / location'),transportLabel(row,'location',english)),field(context,t('সময়সূচি','Operating hours'),tv(row,'hours')),field(context,t('প্রথম / শেষ গাড়ি','First / last service'),tv(row,'firstLast')),
   field(context,t('যোগাযোগ','Business contact'),phone??''),field(context,t('তথ্যের উৎস','Source type'),tv(row,'sourceType')),field(context,t('উৎস পর্যালোচনা','Source reviewed'),tv(row,'checkedOn')),field(context,t('নোট','Notes'),transportLabel(row,'notes',english)),
   if(phone!=null)OutlinedButton.icon(onPressed:()=>openTransport(context,Uri(scheme:'tel',path:phone)),icon:const Icon(Icons.call),label:Text(t('কাউন্টারে কল','Call counter'))),
   if(map!=null)OutlinedButton.icon(onPressed:()=>openTransport(context,map),icon:const Icon(Icons.map_outlined),label:Text(route?t('Google Maps সড়কপথ (বাসের নিশ্চিত রুট নয়)','Google Maps road directions (not a bus itinerary)'):t('ম্যাপে কাউন্টার খুঁজুন','Find counter on map'))),
   for(final k in ['sourceUrl','extraSourceUrl','facebook'])if(transportSource(tv(row,k))!=null)TextButton.icon(onPressed:()=>openTransport(context,transportSource(tv(row,k))!),icon:const Icon(Icons.open_in_new),label:Text(k=='sourceUrl'?t('মূল উৎস','Original source'):k=='extraSourceUrl'?t('দ্বিতীয় উৎস','Second source'):'Facebook')),
   TextButton.icon(onPressed:()=>report(context),icon:const Icon(Icons.flag_outlined),label:Text(t('ভুল তথ্য রিপোর্ট','Report incorrect information')))
  ]));
 }
}

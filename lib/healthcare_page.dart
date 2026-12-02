import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'health_data.dart';
import 'healthcare_map.dart';
import 'health_appointments.dart';
import 'premium_theme.dart';

const healthIcons=<String,IconData>{
 'government':Icons.local_hospital_outlined,'private':Icons.apartment_outlined,'clinic':Icons.medical_services_outlined,'community':Icons.groups_outlined,'union':Icons.location_city_outlined,'doctor':Icons.person_outline,'diagnostic':Icons.biotech_outlined,'ambulance':Icons.airport_shuttle_outlined,'pharmacy':Icons.local_pharmacy_outlined,'maternal':Icons.child_care_outlined,'notice':Icons.campaign_outlined,'emergency':Icons.emergency
};
Future<void> launchHealth(BuildContext context,Uri uri)async{
 try{if(await launchUrl(uri,mode:LaunchMode.externalApplication))return;}catch(_){}
 if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('খোলা যায়নি / Unable to open')));
}
String healthTitle(Map<String,dynamic> row,bool en)=>hv(row,en?'titleEn':'titleBn').isEmpty?hv(row,'titleEn'):hv(row,en?'titleEn':'titleBn');
String healthLocation(Map<String,dynamic> row,bool en)=>hv(row,en?'locationEn':'locationBn').isEmpty?hv(row,'locationEn'):hv(row,en?'locationEn':'locationBn');
String healthStatus(String s,bool en)=>en?s:const {'Verified':'উৎস যাচাইকৃত','Cross-Checked':'একাধিক উৎসে মেলে','Unverified':'যাচাই অসম্পূর্ণ','Pending':'পর্যালোচনাধীন'}[s]??s;
class HealthcarePage extends StatefulWidget{
 final bool english;
 final SharedPreferences prefs;
 final String initialKind;
 const HealthcarePage({super.key,required this.english,required this.prefs,this.initialKind=''});
 @override State<HealthcarePage> createState()=>_HealthcarePageState();
}
class _HealthcarePageState extends State<HealthcarePage>{
 late final Future<List<Map<String,dynamic>>> seed=HealthData.seed;
 late final bool connected=Firebase.apps.isNotEmpty;
 late final Stream<DocumentSnapshot<Map<String,dynamic>>>? marker=connected?FirebaseFirestore.instance.collection('healthConfig').doc('v1').snapshots(includeMetadataChanges:true):null;
 late final Stream<QuerySnapshot<Map<String,dynamic>>>? live=connected?FirebaseFirestore.instance.collection('healthDirectory').where('published',isEqualTo:true).snapshots(includeMetadataChanges:true):null;
 final search=TextEditingController(),area=TextEditingController();
 late String kind=widget.initialKind;
 String query='',areaQuery='',specialty='',test='';
 bool savedOnly=false,confirmedOnly=false;
 int limit=30;
 late Set<String> saved=(widget.prefs.getStringList('health-saved')??[]).toSet();
 late List<String> recent=widget.prefs.getStringList('health-recent')??[];
 List<Map<String,dynamic>>? lastLive;
 String t(String bn,String en)=>healthText(widget.english,bn,en);
 @override void dispose(){search.dispose();area.dispose();super.dispose();}
 void choose(String next){Navigator.of(context).push(MaterialPageRoute(builder:(_)=>HealthcarePage(english:widget.english,prefs:widget.prefs,initialKind:next)));}
 void remember(String value){
  final q=value.trim();if(q.isEmpty)return;
  // Do not store possible phone numbers or clinical free text as recent history.
  if(RegExp(r'[0-9০-৯]').hasMatch(q)||q.length>50)return;
  final safe=healthKinds.values.expand((v)=>v).any((s)=>s.toLowerCase()==q.toLowerCase())||doctorSpecialties.any((s)=>s.toLowerCase()==q.toLowerCase());
  if(!safe)return;
  setState(()=>recent=[q,...recent.where((r)=>r!=q)].take(5).toList());widget.prefs.setStringList('health-recent',recent);
 }
 void reset(){setState((){query='';areaQuery='';specialty='';test='';limit=30;savedOnly=false;confirmedOnly=false;search.clear();area.clear();});}
 void toggleSaved(String id){setState((){if(!saved.add(id))saved.remove(id);});widget.prefs.setStringList('health-saved',saved.toList());}
 Future<void> refresh()async{if(!connected)return;try{await FirebaseFirestore.instance.collection('healthDirectory').where('published',isEqualTo:true).get(const GetOptions(source:Source.server));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('লাইভ তথ্য পাওয়া যায়নি','Live directory unavailable'))));}}
 Widget hotline()=>Card(color:Theme.of(context).colorScheme.errorContainer,child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  Text(t('জরুরি সহায়তা','Emergency assistance'),style:Theme.of(context).textTheme.titleLarge?.copyWith(color:Theme.of(context).colorScheme.onErrorContainer)),
  const SizedBox(height:6),Text(t('প্রাণসংকট হলে ৯৯৯-এ কল করুন। অ্যাপ অ্যাম্বুলেন্স পাঠায় না।','For life-threatening emergencies call 999. This app does not dispatch ambulances.')),
  const SizedBox(height:10),SizedBox(width:double.infinity,child:FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:Theme.of(context).colorScheme.error,foregroundColor:Theme.of(context).colorScheme.onError),onPressed:()=>launchHealth(context,Uri(scheme:'tel',path:'999')),icon:const Icon(Icons.call),label:Text(t('জরুরি কল — ৯৯৯','Emergency call — 999')))),
  TextButton(onPressed:()=>launchHealth(context,Uri.parse('https://www.police.gov.bd/en/hot_line_number')),child:Text(t('সরকারি হটলাইন উৎস','Official hotline source')))
 ])));
 Widget categoryGrid(List<Map<String,dynamic>> rows)=>LayoutBuilder(builder:(context,c){
  final width=(c.maxWidth-10)/2;
  return Wrap(spacing:10,runSpacing:0,children:[for(final entry in healthKinds.entries)SizedBox(width:width,child:Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>choose(entry.key),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Container(width:44,height:44,decoration:BoxDecoration(color:Theme.of(context).colorScheme.primaryContainer,borderRadius:BorderRadius.circular(12)),child:Icon(healthIcons[entry.key],color:Theme.of(context).colorScheme.onPrimaryContainer)),
   const SizedBox(height:10),Text(entry.value[widget.english?1:0],style:Theme.of(context).textTheme.titleMedium),const SizedBox(height:4),Text('${rows.where((r)=>healthKind(r,entry.key)).length} '+t('টি তথ্য','listings'),style:Theme.of(context).textTheme.bodySmall),
  ])))) )]);
 });
 Widget card(Map<String,dynamic> row){
  final id=hv(row,'id'),loc=healthLocation(row,widget.english),status=hv(row,'verification'),phone=healthPhone(row);
  final cs=Theme.of(context).colorScheme;
  return Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>HealthDetails(row:row,english:widget.english))),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Container(width:44,height:44,decoration:BoxDecoration(color:cs.primaryContainer,borderRadius:BorderRadius.circular(12)),child:Icon(healthIcons[row['kind']]??Icons.medical_services_outlined,color:cs.onPrimaryContainer)),
    const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text(healthTitle(row,widget.english),style:Theme.of(context).textTheme.titleMedium),
     Text(healthKinds[row['kind']]?[widget.english?1:0]??'',style:Theme.of(context).textTheme.bodySmall),
     if(loc.isNotEmpty)Text(loc,maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodySmall),
     if(hv(row,'specialty').isNotEmpty)Text(hv(row,'specialty'),maxLines:2,overflow:TextOverflow.ellipsis),
     Text(healthStatus(status,widget.english),style:Theme.of(context).textTheme.labelMedium?.copyWith(color:confirmedHealth(row)?cs.primary:cs.onSurfaceVariant)),
    ])),IconButton(tooltip:t('সংরক্ষণ','Save facility'),onPressed:()=>toggleSaved(id),icon:Icon(saved.contains(id)?Icons.bookmark:Icons.bookmark_outline))
   ]),
   const SizedBox(height:8),
   Text(hv(row,widget.english?'descriptionEn':'descriptionBn'),maxLines:3,overflow:TextOverflow.ellipsis),
   if(hv(row,'checkedOn').isNotEmpty)Text(t('উৎস পর্যালোচনা: ','Source checked: ')+hv(row,'checkedOn'),style:Theme.of(context).textTheme.bodySmall),
   Wrap(spacing:8,children:[if(phone!=null)OutlinedButton.icon(onPressed:()=>launchHealth(context,Uri(scheme:'tel',path:phone)),icon:const Icon(Icons.call,size:18),label:Text(t('কল করুন','Call'))),TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>HealthDetails(row:row,english:widget.english))),child:Text(t('বিস্তারিত','Details')))])
  ]))));
 }
 Widget render(List<Map<String,dynamic>> raw,String notice){
  final rows=dedupHealth(raw.where(healthVisible));
  final filtered=rows.where((r)=>healthSearch(r,query,kind,areaQuery,specialty,test)&&(!savedOnly||saved.contains(hv(r,'id')))&&(!confirmedOnly||confirmedHealth(r))).toList();
  return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   if(notice.isNotEmpty)Text(notice,style:Theme.of(context).textTheme.bodySmall),
   if(kind.isEmpty&&query.isEmpty&&areaQuery.isEmpty&&!savedOnly)...[
    const SizedBox(height:12),Text(t('স্বাস্থ্যসেবা বিভাগ','Healthcare categories'),style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:10),categoryGrid(rows),
    const SizedBox(height:16),Text(t('সকল স্বাস্থ্যসেবা','All healthcare listings'),style:Theme.of(context).textTheme.titleLarge)
   ],
   if(kind=='doctor')...[
    const SizedBox(height:10),DropdownButtonFormField<String>(initialValue:specialty,isExpanded:true,decoration:InputDecoration(labelText:t('বিশেষত্ব','Specialty')),items:[DropdownMenuItem(value:'',child:Text(t('সব','All'))),...doctorSpecialties.map((s)=>DropdownMenuItem(value:s,child:Text(s)))],onChanged:(v)=>setState((){specialty=v??'';limit=30;})),
    const SizedBox(height:8),Text(t('শুধু উৎসে উল্লেখ থাকা বিশেষত্ব দেখানো হয়।','Only source-backed specialties are listed.'))
   ],
   if(kind=='diagnostic')...[
    const SizedBox(height:10),DropdownButtonFormField<String>(initialValue:test,isExpanded:true,decoration:InputDecoration(labelText:t('পরীক্ষা','Test')),items:[DropdownMenuItem(value:'',child:Text(t('সব','All'))),...diagnosticTests.map((s)=>DropdownMenuItem(value:s,child:Text(s)))],onChanged:(v)=>setState((){test=v??'';limit=30;})),
    Text(t('নির্দিষ্ট পরীক্ষার প্রাপ্যতা নিশ্চিত না হলে তালিকায় দেখানো হয় না।','Tests are not inferred from the facility name.'))
   ],
   Row(children:[Expanded(child:Text('${filtered.length} '+t('টি তথ্য','listings'),style:Theme.of(context).textTheme.labelLarge)),TextButton(onPressed:reset,child:Text(t('রিসেট','Reset')))]),
   if(healthMapPoints(filtered).isNotEmpty)OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>HealthcareMapPage(english:widget.english,records:filtered))),icon:const Icon(Icons.map_outlined),label:Text(t('যাচাইকৃত অবস্থান ম্যাপে','Verified locations on map'))),
   if(filtered.isEmpty)Card(child:Padding(padding:const EdgeInsets.all(20),child:Column(children:[const Icon(Icons.search_off,size:34),const SizedBox(height:8),Text(t('এই ফিল্টারে প্রকাশিত তথ্য নেই।','No published records for these filters.')),TextButton(onPressed:reset,child:Text(t('ফিল্টার মুছুন','Clear filters')))]))),
   for(final r in filtered.take(limit))card(r),
   if(filtered.length>limit)OutlinedButton(onPressed:()=>setState(()=>limit+=30),child:Text(t('আরও দেখুন','Show more')))
  ]);
 }
 Widget dataView(List<Map<String,dynamic>> local){
  final fallback=t('সংরক্ষিত ডিরেক্টরি · উৎস যাচাইয়ের তারিখ দেখুন।','Bundled directory · see source check dates.');
  if(!connected)return render(HealthData.cached(widget.prefs)??local,t('অফলাইন তথ্য · ','Offline data · ')+(widget.prefs.getString('health-cache-date')??'2026-12-02'));
  return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:marker,builder:(context,m){
   final migrated=m.data?.exists==true||widget.prefs.getBool('health-migrated')==true;
   if(m.data?.exists==true&&!m.data!.metadata.isFromCache)widget.prefs.setBool('health-migrated',true);
   return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:live,builder:(context,s){
    final cached=HealthData.cached(widget.prefs);
    if(s.hasError||!s.hasData)return render(lastLive??cached??local,fallback);
    final remote=s.data!.docs.map((d)=>{'id':d.id,...d.data()}).toList();
    final isCache=s.data!.metadata.isFromCache;
    if(migrated&&!isCache){
     lastLive=remote;
     if(s.data!.docChanges.isNotEmpty||cached==null)HealthData.cache(widget.prefs,remote).catchError((_){});
     return render(remote,t('প্রকাশিত ডিরেক্টরি · বর্তমান সেবা ফোনে নিশ্চিত করুন।','Published directory · confirm current services directly.'));
    }
    if(migrated)return render(lastLive??cached??remote,t('অফলাইন ডিরেক্টরি · লাইভ নয়','Offline directory · not live'));
    final merged=<String,Map<String,dynamic>>{for(final r in local)hv(r,'id'):r,for(final r in remote)hv(r,'id'):r};
    return render(merged.values.toList(),fallback);
   });
  });
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(kind.isEmpty?t('স্বাস্থ্যসেবা','Healthcare'):healthKinds[kind]?[widget.english?1:0]??t('স্বাস্থ্যসেবা','Healthcare'))),body:SafeArea(child:RefreshIndicator(onRefresh:refresh,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(20),children:[
  if(kind.isEmpty||kind=='emergency'||kind=='ambulance')hotline(),
  if(kind=='emergency')Text(t('জরুরি পরিস্থিতিতে কাছের একজন বিশ্বস্ত প্রাপ্তবয়স্কের সহায়তা নিন এবং জরুরি অপারেটরের নির্দেশ অনুসরণ করুন।','In an emergency, seek help from a trusted nearby adult and follow the emergency operator’s instructions.')),
  Text(kind.isEmpty?t('মীরসরাই স্বাস্থ্যসেবা','Mirsarai healthcare'):healthKinds[kind]?[widget.english?1:0]??'',style:Theme.of(context).textTheme.headlineMedium),
  const SizedBox(height:8),Text(t('উৎস-ভিত্তিক তথ্য; চিকিৎসা, সময় বা শয্যা প্রাপ্যতার নিশ্চয়তা নয়।','Source-backed directory; not a guarantee of care, hours or bed availability.')),
  const SizedBox(height:16),
  TextField(controller:search,onChanged:(v)=>setState((){query=v;limit=30;}),onSubmitted:remember,decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:t('নাম, এলাকা, বিশেষত্ব খুঁজুন','Search name, area, specialty'),suffixIcon:IconButton(tooltip:t('মুছুন','Clear'),onPressed:()=>setState((){search.clear();query='';limit=30;}),icon:const Icon(Icons.close)))),
  if(recent.isNotEmpty)Wrap(spacing:6,children:[for(final q in recent)ActionChip(label:Text(q),onPressed:()=>setState((){search.text=q;query=q;}))]),
  const SizedBox(height:10),TextField(controller:area,onChanged:(v)=>setState((){areaQuery=v;limit=30;}),decoration:InputDecoration(prefixIcon:const Icon(Icons.location_on_outlined),labelText:t('গ্রাম / ইউনিয়ন / এলাকা','Village / union / area'))),
  Wrap(spacing:8,children:[FilterChip(label:Text(t('সংরক্ষিত','Saved')),selected:savedOnly,onSelected:(v)=>setState(()=>savedOnly=v)),FilterChip(label:Text(t('যাচাইকৃত উৎস','Confirmed source')),selected:confirmedOnly,onSelected:(v)=>setState(()=>confirmedOnly=v))]),
  if(kind.isEmpty||kind=='doctor')OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>HealthAppointmentsPage(english:widget.english))),icon:const Icon(Icons.calendar_month_outlined),label:Text(t('আমার অ্যাপয়েন্টমেন্ট','My appointments'))),
  const SizedBox(height:10),
  FutureBuilder<List<Map<String,dynamic>>>(future:seed,builder:(context,s){if(s.hasError)return Text(t('ডিরেক্টরি লোড হয়নি','Directory unavailable'));if(!s.hasData)return const DirectorySkeleton();return dataView(s.data!);})
 ]))));
}
class HealthDetails extends StatelessWidget{
 final Map<String,dynamic> row;
 final bool english;
 const HealthDetails({super.key,required this.row,required this.english});
 String t(String bn,String en)=>healthText(english,bn,en);
 Widget field(BuildContext context,String label,String value)=>value.isEmpty?const SizedBox.shrink():Padding(padding:const EdgeInsets.only(bottom:12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:Theme.of(context).textTheme.labelMedium),SelectableText(value)]));
 Future<void> report(BuildContext context)async{
  final user=Firebase.apps.isEmpty?null:FirebaseAuth.instance.currentUser;
  if(user==null||!user.emailVerified){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('যাচাইকৃত অ্যাকাউন্টে লগইন করুন','Sign in with a verified email'))));return;}
  final reason=await showDialog<String>(context:context,builder:(c)=>SimpleDialog(title:Text(t('কোন তথ্যটি ভুল?','What needs correction?')),children:[for(final item in healthReportReasons)SimpleDialogOption(onPressed:()=>Navigator.pop(c,item),child:Text(item))]));
  if(reason==null||!context.mounted)return;
  try{final ref=FirebaseFirestore.instance.collection('healthReports').doc('${user.uid}_${hv(row,'id')}');await ref.set({'uid':user.uid,'facilityId':hv(row,'id'),'reason':reason,'status':'pending','createdAt':FieldValue.serverTimestamp()});if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('পর্যালোচনার জন্য পাঠানো হয়েছে','Sent for review'))));}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('পাঠানো যায়নি বা আগে রিপোর্ট করা হয়েছে','Unable to send or already reported'))));}
 }
 @override Widget build(BuildContext context){
  final phone=healthPhone(row),map=healthMap(row),src=healthSource(hv(row,'sourceUrl'));
  final emergency=confirmedHealth(row)&&row['emergencyPhoneVerified']==true?healthPhone({...row,'phone':row['emergencyPhone'],'phoneVerified':true}):null;
  return Scaffold(appBar:AppBar(title:Text(t('প্রতিষ্ঠানের তথ্য','Healthcare details'))),body:ListView(padding:const EdgeInsets.all(20),children:[
   Text(healthTitle(row,english),style:Theme.of(context).textTheme.headlineMedium),
   const SizedBox(height:8),Text(healthStatus(hv(row,'verification'),english),style:Theme.of(context).textTheme.labelLarge),
   const SizedBox(height:8),Text(t('যাচাইকরণ শুধু উল্লেখিত উৎসে থাকা তথ্যের জন্য। আজকের সময়সূচি ও সেবা নিশ্চিত করুন।','Verification refers to source-backed fields, not present-day service availability.')),
   if(hv(row,'kind')=='ambulance'||row['ambulanceListed']==true)Text(t('অ্যাম্বুলেন্সের বর্তমান প্রাপ্যতা নিশ্চিত নয়। কল করলে গাড়ি পাঠানো হয় না।','Ambulance availability is not confirmed. Opening the dialer does not dispatch a vehicle.')),
   const SizedBox(height:16),
   if(phone!=null)FilledButton.icon(onPressed:()=>launchHealth(context,Uri(scheme:'tel',path:phone)),icon:const Icon(Icons.call),label:Text(t('কল করুন — ','Call — ')+phone))else Text(t('যাচাইকৃত যোগাযোগ নম্বর নেই','Verified contact unavailable')),
   if(emergency!=null)FilledButton.icon(onPressed:()=>launchHealth(context,Uri(scheme:'tel',path:emergency)),icon:const Icon(Icons.emergency),label:Text(t('জরুরি যোগাযোগ','Emergency contact'))),
   if(map!=null)OutlinedButton.icon(onPressed:()=>launchHealth(context,map),icon:const Icon(Icons.directions_outlined),label:Text(map.path.contains('/dir/')?t('দিকনির্দেশনা','Get directions'):t('ঠিকানা ম্যাপে খুঁজুন','Search address on map'))),
   OutlinedButton.icon(onPressed:()=>Share.share([healthTitle(row,english),healthLocation(row,english),healthStatus(hv(row,'verification'),english),if(phone!=null)phone,if(src!=null)src.toString()].where((x)=>x.isNotEmpty).join('\n')),icon:const Icon(Icons.share_outlined),label:Text(t('তথ্য শেয়ার','Share information'))),
   const SizedBox(height:16),Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    field(context,t('ধরন','Category'),healthKinds[row['kind']]?[english?1:0]??''),
    field(context,t('ঠিকানা','Address'),healthLocation(row,english)),field(context,t('গ্রাম','Village'),hv(row,'village')),field(context,t('ইউনিয়ন','Union'),hv(row,'union')),
    field(context,t('রেজিস্ট্রি আইডি','Registry ID'),hv(row,'registryId')),field(context,t('বিবরণ','Description'),hv(row,english?'descriptionEn':'descriptionBn')),
    field(context,t('সেবা','Services'),hv(row,english?'services':'servicesBn').isEmpty?hv(row,'services'):hv(row,english?'services':'servicesBn')),
    field(context,t('বিভাগ','Departments'),hv(row,'departments')),field(context,t('পরীক্ষা','Tests'),hv(row,'tests')),field(context,t('সময়সূচি','Opening hours'),hv(row,'hours')),
    field(context,t('বিশেষত্ব','Specialty'),hv(row,'specialty')),field(context,t('কর্মস্থল','Workplace'),hv(row,'workplace')),field(context,t('যোগ্যতা','Qualification'),hv(row,'qualification')),field(context,t('চেম্বার','Chamber'),hv(row,'chamber')),field(context,t('রোগী দেখার সময়','Visiting schedule'),hv(row,'schedule')),field(context,t('ফি','Consultation fee'),hv(row,'fee')),
    field(context,t('আয়োজক','Organizer'),hv(row,'organizer')),field(context,t('তারিখ / সময়','Date / time'),hv(row,'eventTime')),field(context,t('নিবন্ধন নির্দেশনা','Registration instructions'),hv(row,'registration')),
    field(context,t('উৎস','Source'),hv(row,'sourceType')),field(context,t('উৎস পর্যালোচনা','Last source review'),hv(row,'checkedOn')),
   ]))),
   if(row['kind']=='doctor')...[
    if(appointmentAvailable(row))FilledButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AppointmentRequestPage(doctor:row,english:english))),child:Text(t('অ্যাপয়েন্টমেন্ট অনুরোধ','Request appointment')))else Text(t('অনলাইন অ্যাপয়েন্টমেন্ট নিশ্চিত নয়। প্রতিষ্ঠানের সঙ্গে যোগাযোগ করুন।','Online appointments are not confirmed. Contact the institution directly.'))
   ],
   for(final k in ['sourceUrl','extraSourceUrl','website','facebook'])if(healthSource(hv(row,k))!=null)OutlinedButton.icon(onPressed:()=>launchHealth(context,healthSource(hv(row,k))!),icon:const Icon(Icons.open_in_new,size:18),label:Text(k=='sourceUrl'?t('মূল তথ্যসূত্র','Original source'):k=='extraSourceUrl'?t('দ্বিতীয় উৎস','Second source'):k)),
   TextButton.icon(onPressed:()=>report(context),icon:const Icon(Icons.flag_outlined),label:Text(t('ভুল তথ্য রিপোর্ট','Report incorrect information')))
  ]));
 }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'directory.dart';
import 'donor_registration.dart';
import 'premium_theme.dart';
import 'government_services.dart';
import 'directory_filters.dart';
import 'job_workspace.dart';

class DirectoryPage extends StatefulWidget {
  final String category,title,description;
  final int index;
  final bool english;
  final SharedPreferences prefs;
  const DirectoryPage({super.key,required this.category,required this.title,required this.description,required this.index,required this.english,required this.prefs});
  @override State<DirectoryPage> createState()=>_DirectoryPageState();
}
class _DirectoryPageState extends State<DirectoryPage> {
  String query='', filter='', donorArea='',locationFilter='',villageFilter='',unionFilter='',companyFilter='',experienceFilter='',salaryFilter='',deadlineFilter='';
  int displayLimit=30;
  final searchController=TextEditingController(),locationController=TextEditingController(),educationVillageController=TextEditingController(),unionController=TextEditingController(),companyController=TextEditingController(),experienceController=TextEditingController(),salaryController=TextEditingController();
  late final TextEditingController villageSearch=TextEditingController();
  List<Map<String,dynamic>>? lastTourism;
  bool tourismMigrated=false;
  late final Stream<DocumentSnapshot<Map<String,dynamic>>>? tourismStatus=connected&&widget.category=='Tourism'?FirebaseFirestore.instance.collection('directoryConfig').doc('tourism-v5').snapshots(includeMetadataChanges:true):null;
  @override void dispose(){villageSearch.dispose();searchController.dispose();locationController.dispose();educationVillageController.dispose();unionController.dispose();companyController.dispose();experienceController.dispose();salaryController.dispose();super.dispose();}
  late final Stream<QuerySnapshot<Map<String,dynamic>>>? donorStream=connected&&widget.category=='Blood donation'?FirebaseFirestore.instance.collection('donorProfiles').where('published',isEqualTo:true).snapshots(includeMetadataChanges:true):null;
  final groups=<String,String>{'Administration':'প্রশাসন','Store & supply chain':'স্টোর ও সাপ্লাই চেইন','Quality control':'মান নিয়ন্ত্রণ','Production':'উৎপাদন','Engineering':'ইঞ্জিনিয়ারিং','HR':'মানবসম্পদ','Accounts':'হিসাব','School':'স্কুল','College':'কলেজ','School & college':'স্কুল ও কলেজ','Primary':'প্রাথমিক','Madrasa':'মাদ্রাসা','Lake & park':'লেক ও পার্ক'};
  String groupName(String key)=>widget.english?key:({
 'Primary Schools':'প্রাথমিক বিদ্যালয়','Secondary Schools':'মাধ্যমিক বিদ্যালয়','Higher Secondary Colleges':'উচ্চ মাধ্যমিক কলেজ','Colleges':'কলেজ','Madrasas':'মাদ্রাসা','Technical and Vocational Institutions':'কারিগরি ও বৃত্তিমূলক প্রতিষ্ঠান','Other Educational Institutions':'অন্যান্য শিক্ষা প্রতিষ্ঠান',
 'Human Resources':'মানবসম্পদ','Accounting and Finance':'হিসাব ও অর্থ','Store and Supply Chain':'স্টোর ও সরবরাহ','Quality Control':'মান নিয়ন্ত্রণ','Other categories':'অন্যান্য বিভাগ',...groups}[key]??key);
  String group(Map<String,dynamic> row)=>widget.category=='Education'?institutionType(row):widget.category=='Jobs'?jobDepartment(row):(widget.category=='Blood donation'?row['bloodGroup']:row['subcategory'])?.toString()??'';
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
  bool donorAllowed(Map<String,dynamic> row)=>row['category']!='Blood donation'||field(row,'bloodGroup').isEmpty&&field(row,'phone').isEmpty||(row['adultConfirmed']==true&&row['donorConsent']==true);
  Future<void> dial(String number) async {
    if(!RegExp(r'^\+?[0-9]{3,15}$').hasMatch(number))return;
    try{if(await launchUrl(Uri(scheme:'tel',path:number)))return;}catch(_){}
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('কল করা যায়নি।','Could not open dialer.'))));
  }
  String field(Map<String,dynamic> row,String key)=>(row[key]??'').toString().trim();
  String localized(Map<String,dynamic> row,String key)=>field(row,widget.english?key+'En':key+'Bn').isNotEmpty?field(row,widget.english?key+'En':key+'Bn'):field(row,key+'En');
  String description(Map<String,dynamic> row)=>widget.category=='Education'?cleanInstitutionDescription(value(row,'description'),field(row,'eiin')):value(row,'description');
  String deadline(Map<String,dynamic> row){final raw=row['expiresAt'];return raw==null?'':(raw is Timestamp?raw.toDate():DateTime.tryParse(raw.toString()))?.toUtc().add(const Duration(hours:6)).toIso8601String().split('T').first??'';}
  Widget info(String label,String val)=>val.isEmpty?const SizedBox.shrink():Padding(padding:const EdgeInsets.only(bottom:12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:Theme.of(context).textTheme.labelMedium),const SizedBox(height:4),SelectableText(val)]));
  Widget photo(Map<String,dynamic> row,{double height=190}){
    final url=field(row,'imageUrl');
    Widget missing()=>Container(height:height,width:double.infinity,color:Theme.of(context).colorScheme.surfaceContainerHighest,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[const Icon(Icons.landscape_outlined,size:36),Text(t('ছবি পাওয়া যায়নি','Photo unavailable'))]));
    Widget remote()=>url.startsWith('https://')?Image.network(url,width:double.infinity,height:height,fit:BoxFit.cover,cacheWidth:1000,errorBuilder:(_,__,___)=>missing()):missing();
    final id=field(row,'id');
    final known={'mahamaya','bawachara','muhuri','arshinagar','khaiyachara','ruposhi'};
    return ClipRRect(borderRadius:BorderRadius.circular(8),child:known.contains(id)?Image.asset('assets/tourism/$id.jpg',width:double.infinity,height:height,fit:BoxFit.cover,cacheWidth:1000,errorBuilder:(_,__,___)=>remote()):remote());
  }
  void details(Map<String,dynamic> row) {
    final map=field(row,'mapQuery'),phone=field(row,'phone'),apply=field(row,'applicationUrl');
    Navigator.of(context).push(MaterialPageRoute(builder:(ctx)=>Scaffold(appBar:AppBar(title:Text(widget.title)),body:ListView(padding:const EdgeInsets.all(24),children:[
      if(field(row,'imageUrl').isNotEmpty)...[photo(row),if(field(row,'imageCredit').isNotEmpty)Text(field(row,'imageCredit'),style:Theme.of(ctx).textTheme.bodySmall),if(field(row,'imageSourceUrl').isNotEmpty)TextButton(onPressed:()=>source(field(row,'imageSourceUrl')),child:Text(t('ছবির উৎস ও লাইসেন্স','Photo source and license'))),const SizedBox(height:16)],
      Text(value(row,'title'),style:Theme.of(ctx).textTheme.headlineMedium),
      const SizedBox(height:16),SelectableText(description(row)),const SizedBox(height:24),
      info(t('ধরন','Category'),groupName(group(row))),
      info('EIIN',field(row,'eiin')),
      info(t('বিদ্যালয় কোড','School code'),field(row,'schoolCode')),
      info(t('অবস্থান','Location'),localized(row,'location')),
      info(t('কোম্পানি','Company'),field(row,'company')),
      info(t('পদসংখ্যা','Vacancies'),field(row,'vacancies')),
      info(t('যোগ্যতা','Qualification'),field(row,'qualification')),
      info(t('অভিজ্ঞতা','Experience'),field(row,'experience')),
      info(t('বেতন','Salary'),field(row,'salary')),
      if(row['expiresAt']!=null)info(t('আবেদনের শেষ তারিখ','Application deadline'),row['expiresAt'] is Timestamp?(row['expiresAt'] as Timestamp).toDate().toUtc().add(const Duration(hours:6)).toIso8601String().split('T').first:field(row,'expiresAt').split('T').first),
      info(t('রক্তের গ্রুপ','Blood group'),field(row,'bloodGroup')),
      if(phone.isNotEmpty&&donorAllowed(row))...[info(t('যোগাযোগ','Contact'),phone),FilledButton.icon(onPressed:()=>dial(phone),icon:const Icon(Icons.call),label:Text(t('কল করুন','Call')))],
      info(t('যাতায়াত','Getting there'),localized(row,'route')),
      if(map.isNotEmpty&&widget.category!='Blood donation')OutlinedButton.icon(onPressed:()=>source(Uri.https('www.google.com','/maps/search/',{'api':'1','query':map}).toString()),icon:const Icon(Icons.map_outlined),label:Text(t('ম্যাপে দেখুন','Open in Maps'))),
      if(widget.category=='Jobs')...[
       FilledButton.icon(onPressed:allowedApplicationLink(apply)?()=>reviewJobApplication(ctx,row,widget.prefs,widget.english):null,icon:const Icon(Icons.open_in_new),label:Text(t('আবেদন করুন','Apply now'))),
       OutlinedButton.icon(onPressed:()async{await JobWorkspaceStore.current(widget.prefs).saveJob(row);if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(t('চাকরি সংরক্ষিত','Job saved'))));},icon:const Icon(Icons.bookmark_add_outlined),label:Text(t('সংরক্ষণ করুন','Save job'))),
       TextButton(onPressed:()=>Navigator.push(ctx,MaterialPageRoute(builder:(_)=>JobWorkspacePage(prefs:widget.prefs,english:widget.english))),child:Text(t('আমার আবেদন ও CV','My applications & CVs')))
      ]else if(apply.startsWith('https://'))FilledButton.icon(onPressed:()=>source(apply),icon:const Icon(Icons.open_in_new),label:Text(t('আবেদনের বিজ্ঞপ্তি','Application listing'))),
      if(widget.category=='Jobs')Text(t('আবেদনের আগে নিয়োগদাতা ও শর্ত যাচাই করুন। চাকরির জন্য টাকা দেবেন না।','Verify the employer and terms before applying. Never pay for a job.')),
      const SizedBox(height:16),
      info(t('উৎসের ধরন','Source type'),field(row,'sourceType')),
      if(row['checkedOn']!=null)Text(t('তথ্যসূত্র পর্যালোচনার তারিখ: ','Source reviewed: ')+row['checkedOn'].toString()),
      if(field(row,'sourceUrl').startsWith('https://'))OutlinedButton.icon(onPressed:()=>source(field(row,'sourceUrl')),icon:const Icon(Icons.open_in_new),label:Text(t('মূল তথ্যসূত্র','Original source')))
    ]))));
  }
  Widget tourismCard(Map<String,dynamic> row)=>Card(elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:BorderSide(color:Theme.of(context).colorScheme.outlineVariant)),clipBehavior:Clip.antiAlias,margin:const EdgeInsets.only(bottom:16),child:InkWell(onTap:()=>details(row),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    AspectRatio(aspectRatio:16/9,child:photo(row,height:190)),Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(value(row,'title'),style:Theme.of(context).textTheme.titleLarge),
      const SizedBox(height:6),Text(localized(row,'location')),const SizedBox(height:8),Text(value(row,'description'),maxLines:3,overflow:TextOverflow.ellipsis),
      const SizedBox(height:10),Text(t('বিস্তারিত দেখুন','View details'),style:TextStyle(color:Theme.of(context).colorScheme.primary))
    ]))
  ])));
  Widget donorCard(Map<String,dynamic> row){
    final cs=Theme.of(context).colorScheme;
    final number=field(row,'phone');
    return Card(elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:BorderSide(color:cs.outlineVariant)),margin:const EdgeInsets.only(bottom:12),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Icon(Icons.bloodtype_outlined,color:cs.error),const SizedBox(width:6),Text(field(row,'bloodGroup'),style:Theme.of(context).textTheme.titleLarge?.copyWith(color:cs.error,fontWeight:FontWeight.bold))]),
      const SizedBox(height:8),Text(value(row,'title'),style:Theme.of(context).textTheme.titleMedium),
      const SizedBox(height:6),Row(children:[const Icon(Icons.location_on_outlined,size:17),const SizedBox(width:6),Expanded(child:Text(localized(row,'location')))]),
      const Divider(),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:number.isEmpty?null:()=>dial(number),icon:const Icon(Icons.call_outlined),label:Text(number)))
    ])));
  }
  Widget combined(List<Map<String,dynamic>> rows,String notice){
    if(donorStream==null)return render(rows,notice);
    return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:donorStream,builder:(ctx,s){
      if(s.hasError)return render(rows,t('নতুন দাতার তালিকা আপাতত পাওয়া যাচ্ছে না।','Self-registered donor directory unavailable.'));
      final data=s.data;
      final fresh=data!=null&&!data.metadata.isFromCache?data.docs.map((d)=>{'id':'self-'+d.id,...d.data()}).toList():<Map<String,dynamic>>[];
      final phones=rows.map((r)=>field(r,'phone')).where((p)=>p.isNotEmpty).toSet();
      return render([...rows,...fresh.where((r)=>phones.add(field(r,'phone')))],notice);
    });
  }
  IconData listingIcon()=>const <String,IconData>{'Jobs':Icons.work_outline,'Education':Icons.school_outlined,'Healthcare':Icons.local_hospital_outlined,'Public services':Icons.account_balance_outlined,'Economic zone':Icons.factory_outlined,'Emergency':Icons.emergency,'Agriculture':Icons.grass,'Contacts':Icons.phone_outlined,'Blood donation':Icons.bloodtype_outlined,'Tourism':Icons.landscape_outlined}[widget.category]??Icons.info_outline;
  Widget listingCard(Map<String,dynamic> row){
   final cs=Theme.of(context).colorScheme;
   final loc=localized(row,'location'),kind=groupName(group(row)),company=field(row,'company'),eiin=field(row,'eiin'),school=field(row,'schoolCode');
   return Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>details(row),child:Padding(padding:const EdgeInsets.all(16),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Container(width:44,height:44,decoration:BoxDecoration(color:cs.primaryContainer,borderRadius:BorderRadius.circular(12)),child:Icon(listingIcon(),color:cs.onPrimaryContainer)),
    const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text(value(row,'title'),style:Theme.of(context).textTheme.titleMedium),
     if(company.isNotEmpty)Text(company,style:Theme.of(context).textTheme.bodyMedium),
     if(kind.isNotEmpty||eiin.isNotEmpty||school.isNotEmpty)Padding(padding:const EdgeInsets.only(top:6),child:Wrap(spacing:8,runSpacing:4,children:[if(kind.isNotEmpty)Text(kind,style:Theme.of(context).textTheme.labelMedium?.copyWith(color:cs.primary)),if(eiin.isNotEmpty)Text('EIIN $eiin',style:Theme.of(context).textTheme.bodySmall),if(school.isNotEmpty)Text(t('কোড ','Code ')+school,style:Theme.of(context).textTheme.bodySmall)])),
     if(loc.isNotEmpty)Padding(padding:const EdgeInsets.only(top:6),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.location_on_outlined,size:16,color:cs.primary),const SizedBox(width:4),Expanded(child:Text(loc,style:Theme.of(context).textTheme.bodySmall))])),
     if(widget.category=='Jobs')Padding(padding:const EdgeInsets.only(top:6),child:Wrap(spacing:10,runSpacing:4,children:[if(field(row,'salary').isNotEmpty)Text(field(row,'salary'),style:Theme.of(context).textTheme.labelMedium),if(field(row,'experience').isNotEmpty)Text(field(row,'experience'),style:Theme.of(context).textTheme.bodySmall),if(deadline(row).isNotEmpty)Text(t('শেষ তারিখ: ','Deadline: ')+deadline(row),style:Theme.of(context).textTheme.bodySmall)])),
     if(description(row).isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:Text(description(row),maxLines:3,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodyMedium)),
    ])),const SizedBox(width:6),Icon(Icons.chevron_right,color:cs.primary,size:20)
   ]))));
  }
  void clearFilters(){setState((){query='';filter='';donorArea='';locationFilter='';villageFilter='';unionFilter='';companyFilter='';experienceFilter='';salaryFilter='';deadlineFilter='';displayLimit=30;for(final c in [searchController,villageSearch,locationController,educationVillageController,unionController,companyController,experienceController,salaryController])c.clear();});}
  Widget filterInput(TextEditingController c,String label,ValueChanged<String> change)=>Padding(padding:const EdgeInsets.only(top:10),child:TextField(controller:c,decoration:InputDecoration(labelText:label),onChanged:(v)=>setState((){change(v);displayLimit=30;})));
  Widget render(List<Map<String,dynamic>> rows,String notice){
    final q=query.trim().toLowerCase();
    final ids=<String>{};
    final available=rows.where(DirectoryData.visible).where(donorAllowed).where((r)=>field(r,'id').isEmpty||ids.add(field(r,'id'))).toList();
    final options=<String>{if(widget.category=='Jobs')...jobDepartments,if(widget.category=='Education')...institutionTypes,if(widget.category=='Blood donation')...['A+','A-','B+','B-','AB+','AB-','O+','O-'],...available.map(group).where((g)=>g.isNotEmpty)}.toList();
    final filtered=available.where((r)=>(filter.isEmpty||group(r)==filter)
      &&containsAny(r,['area','village','villageBn','villageEn','union','unionBn','unionEn','locationBn','locationEn'],widget.category=='Blood donation'?donorArea:locationFilter)
      &&containsAny(r,['village','villageBn','villageEn','locationBn','locationEn'],villageFilter)&&containsAny(r,['union','unionBn','unionEn','locationBn','locationEn'],unionFilter)
      &&containsAny(r,['company'],companyFilter)&&containsAny(r,['experience'],experienceFilter)&&containsAny(r,['salary'],salaryFilter)
      &&(deadlineFilter.isEmpty||deadline(r).startsWith(deadlineFilter))
      &&(containsAny(r,['titleBn','titleEn','descriptionBn','descriptionEn','eiin','schoolCode','locationBn','locationEn','company','bloodGroup','subcategory','experience','salary','qualification'],q)||groupName(group(r)).toLowerCase().contains(q))).toList();
    if(widget.category=='Education')filtered.sort((a,b)=>value(a,'title').compareTo(value(b,'title')));
    if(widget.category=='Jobs')filtered.sort((a,b)=>deadline(a).compareTo(deadline(b)));
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      if(notice.isNotEmpty)Padding(padding:const EdgeInsets.only(bottom:12),child:Text(notice,style:Theme.of(context).textTheme.bodySmall)),
      if(widget.category=='Blood donation')Padding(padding:const EdgeInsets.only(bottom:12),child:Text(t('শুধু সম্মত প্রাপ্তবয়স্ক দাতার তথ্য দেখানো হয়। রক্তের প্রয়োজন হলে হাসপাতাল বা অনুমোদিত রক্তদান সংগঠনের সহায়তা নিন।','Only consenting adult donors are listed. Contact a hospital or authorized blood service for blood needs.'))),
      if(options.isNotEmpty)Padding(padding:const EdgeInsets.only(bottom:12),child:Wrap(spacing:6,runSpacing:4,children:[ChoiceChip(label:Text(t('সব','All')),selected:filter.isEmpty,onSelected:(_)=>setState((){filter='';displayLimit=30;})),...options.map((g)=>ChoiceChip(label:Text(groupName(g)),selected:filter==g,onSelected:(_)=>setState((){filter=g;displayLimit=30;})))])),
      if(widget.category=='Blood donation')filterInput(villageSearch,t('গ্রামের নাম','Village name'),(v)=>donorArea=v),
      if(widget.category!='Blood donation')ExpansionTile(tilePadding:EdgeInsets.zero,title:Text(t('বিস্তারিত ফিল্টার','More filters')),leading:const Icon(Icons.tune),children:[
       filterInput(locationController,t('গ্রাম / ইউনিয়ন / এলাকা','Village / union / area'),(v)=>locationFilter=v),
       if(widget.category=='Education')...[filterInput(educationVillageController,t('গ্রাম','Village'),(v)=>villageFilter=v),filterInput(unionController,t('ইউনিয়ন','Union'),(v)=>unionFilter=v)],
       if(widget.category=='Jobs')...[
        filterInput(companyController,t('কোম্পানি','Company'),(v)=>companyFilter=v),
        filterInput(experienceController,t('অভিজ্ঞতা','Experience'),(v)=>experienceFilter=v),
        filterInput(salaryController,t('বেতন','Salary'),(v)=>salaryFilter=v),
        ListTile(contentPadding:EdgeInsets.zero,title:Text(deadlineFilter.isEmpty?t('আবেদনের তারিখ','Application deadline'):deadlineFilter),trailing:const Icon(Icons.calendar_today_outlined),onTap:()async{final now=DateTime.now();final d=await showDatePicker(context:context,firstDate:DateTime(now.year-1),lastDate:DateTime(now.year+2),initialDate:now);if(d!=null&&mounted)setState(()=>deadlineFilter=d.toIso8601String().split('T').first);}),
       ],TextButton(onPressed:clearFilters,child:Text(t('সব ফিল্টার মুছুন','Clear all filters')))
      ]),
      const SizedBox(height:12),Row(children:[Expanded(child:Text('${filtered.length} '+t('টি তথ্য','listings'),style:Theme.of(context).textTheme.labelLarge)),TextButton(onPressed:clearFilters,child:Text(t('রিসেট','Reset')))]),
      if(filtered.isEmpty)Card(child:Padding(padding:const EdgeInsets.all(24),child:Column(children:[const Icon(Icons.search_off,size:32),const SizedBox(height:8),Text(t('কোনো তথ্য পাওয়া যায়নি','No matching listings')),TextButton(onPressed:clearFilters,child:Text(t('ফিল্টার সরান','Clear filters')))]))),
      for(final r in filtered.take(displayLimit))Entrance(key:ValueKey(field(r,'id')),child:widget.category=='Tourism'&&field(r,'id')!='tourism-directory'?tourismCard(r):widget.category=='Blood donation'&&field(r,'bloodGroup').isNotEmpty?donorCard(r):listingCard(r)),
      if(filtered.length>displayLimit)OutlinedButton(onPressed:()=>setState(()=>displayLimit+=30),child:Text(t('আরও দেখুন','Show more')))
    ]);
  }
  Widget online(List<Map<String,dynamic>> local)=>widget.category=='Tourism'?StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:tourismStatus,builder:(context,marker){if(marker.data?.exists==true)tourismMigrated=true;return liveDirectory(local);}):liveDirectory(local);
  Widget liveDirectory(List<Map<String,dynamic>> local)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:status,builder:(context,config){
    if(config.data?.data()?['initialized']==true&&!initialized){
      initialized=true;
      widget.prefs.setBool('directoryInitialized',true);
    }
    return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:listings,builder:(context,live){
      final fallback=t('সংরক্ষিত তথ্য • বর্তমান অবস্থা উৎস থেকে যাচাই করুন।','Bundled information • confirm current status with the source.');
      if(widget.category=='Tourism'&&(live.hasError||!live.hasData))return render(lastTourism??local,t('সংরক্ষিত পর্যটন তথ্য • বর্তমান প্রবেশাধিকার নিশ্চিত করুন।','Saved tourism guide • confirm current access.'));
      if(live.hasError||!live.hasData)return initialized?combined([],t('লাইভ তথ্য আপাতত পাওয়া যাচ্ছে না।','Live directory temporarily unavailable.')):combined(local,fallback);
      final remote=live.data!.docs.map((d)=>{'id':d.id,...d.data()}).toList();
      final cached=live.data!.metadata.isFromCache;
      if(widget.category=='Tourism'){
        if(!cached)lastTourism=remote;
        final current=cached&&remote.isEmpty?lastTourism:remote;
        final guide=DirectoryData.tourismDisplay(local,current,migrated:tourismMigrated);
        return render(guide,(!tourismMigrated||cached)?t('পর্যটন গাইড • সংরক্ষিত তথ্য থাকতে পারে। বর্তমান প্রবেশাধিকার নিশ্চিত করুন।','Tourism guide • may include saved information. Confirm current access.'):'');
      }
      // Never display stale individual contact profiles from the offline cache.
      if(widget.category=='Blood donation' && cached){
        final organizations=remote.where((r)=>field(r,'bloodGroup').isEmpty&&field(r,'phone').isEmpty).toList();
        return combined(organizations,t('রক্তদাতার ব্যক্তিগত যোগাযোগ দেখতে লাইভ সংযোগ প্রয়োজন।','A live connection is required to display individual donor contacts.'));
      }
      if(initialized)return combined(remote,cached?t('অফলাইন ক্যাশ • তথ্য পুরোনো হতে পারে।','Cached directory • information may be outdated.'):'');
      final merged=<String,Map<String,dynamic>>{for(final r in local)r['id'].toString():r,for(final r in remote)r['id'].toString():r};
      return combined(merged.values.toList(),fallback);
    });
  });
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.title)),body:SafeArea(child:RefreshIndicator(onRefresh:()async{if(connected){try{await FirebaseFirestore.instance.collection('listings').where('category',isEqualTo:widget.category).where('published',isEqualTo:true).get(const GetOptions(source:Source.server));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('সংযোগ পরীক্ষা করুন','Check connection'))));}}},child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(20),children:[
    Text('${widget.index.toString().padLeft(2,'0')} / DIRECTORY',style:TextStyle(fontFamily:'Manrope',fontSize:12,fontWeight:FontWeight.w700,color:Theme.of(context).colorScheme.primary)),
    const SizedBox(height:16),Text(widget.title,style:Theme.of(context).textTheme.headlineMedium),const SizedBox(height:8),Text(widget.description),const SizedBox(height:24),
    if(widget.category=='Blood donation')...[
      FilledButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>DonorRegistrationPage(english:widget.english))),icon:const Icon(Icons.person_add_alt_1),label:Text(t('রক্তদাতা হিসেবে নিবন্ধন / আপডেট','Register / update donor profile'))),
      const SizedBox(height:16)
    ],
    if(widget.category=='Public services')... [ExamServices(english:widget.english),const SizedBox(height:24),Text(t('স্থানীয় সরকারি সেবা','Local public services'),style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12)],
    if(widget.category=='Jobs')... [OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>JobWorkspacePage(prefs:widget.prefs,english:widget.english))),icon:const Icon(Icons.work_history_outlined),label:Text(t('আমার চাকরি, আবেদন ও CV','My jobs, applications & CVs'))),const SizedBox(height:12)],
    TextField(controller:searchController,onChanged:(v)=>setState((){query=v;displayLimit=30;}),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(tooltip:t('মুছুন','Clear'),onPressed:()=>setState((){searchController.clear();query='';displayLimit=30;}),icon:const Icon(Icons.close)),hintText:t('তথ্য খুঁজুন','Search listings'))),
    const SizedBox(height:20),FutureBuilder<List<Map<String,dynamic>>>(future:DirectoryData.seed,builder:(context,seed){
      if(!seed.hasData&&!seed.hasError)return const DirectorySkeleton();
      final local=DirectoryData.local(seed.data??[],widget.category);
      return connected?online(local):render(local,t('সংরক্ষিত তথ্য • বর্তমান অবস্থা যাচাই করুন।','Bundled directory • verify current information.'));
    })
  ]))));
}

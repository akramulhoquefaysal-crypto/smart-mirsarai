import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'directory.dart';

String jobId(Map<String,dynamic> job)=>job['id']?.toString()??'';
bool allowedApplicationLink(String raw){
 final uri=Uri.tryParse(raw);
 if(uri==null||uri.scheme!='https'||uri.userInfo.isNotEmpty||uri.port!=443)return false;
 return const {'bdjobs.com','www.bdjobs.com','jobs.bdjobs.com','mafshoes.com','www.mafshoes.com','aci-bd.com','www.aci-bd.com'}.contains(uri.host.toLowerCase());
}
class JobWorkspaceStore {
 final SharedPreferences prefs;
 final String scope;
 JobWorkspaceStore(this.prefs,this.scope);
 factory JobWorkspaceStore.current(SharedPreferences prefs){
  final uid=Firebase.apps.isEmpty?null:FirebaseAuth.instance.currentUser?.uid;
  return JobWorkspaceStore(prefs,uid??'guest');
 }
 String get key=>'jobWorkspace-v1-$scope';
 Map<String,dynamic> read(){
  try{return Map<String,dynamic>.from(jsonDecode(prefs.getString(key)??'{}') as Map);}catch(_){return {};}
 }
 Future<void> write(Map<String,dynamic> value)=>prefs.setString(key,jsonEncode(value)).then((_){});
 List<Map<String,dynamic>> jobs(Map<String,dynamic> data)=>(data['jobs'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
 Future<void> saveJob(Map<String,dynamic> job)async{
  final id=jobId(job);if(id.isEmpty)return;
  final data=read(),list=jobs(data);
  if(!list.any((j)=>j['id']==id)){
   list.add({'id':id,'titleBn':job['titleBn']??'','titleEn':job['titleEn']??'','company':job['company']??'','applicationUrl':job['applicationUrl']??'','status':'saved','date':DateTime.now().toIso8601String()});
   data['jobs']=list;await write(data);
  }
 }
 Future<void> status(String id,String status)async{
  final data=read(),list=jobs(data);for(final j in list){if(j['id']==id)j['status']=status;}
  data['jobs']=list;await write(data);
 }
}
class JobWorkspacePage extends StatefulWidget{
 final SharedPreferences prefs;
 final bool english;
 const JobWorkspacePage({super.key,required this.prefs,required this.english});
 @override State<JobWorkspacePage> createState()=>_JobWorkspacePageState();
}
class _JobWorkspacePageState extends State<JobWorkspacePage>{
 late final store=JobWorkspaceStore.current(widget.prefs);
 late Map<String,dynamic> data=store.read();
 final fields=['name','email','phone','education','skills','experience'];
 late final controllers={for(final f in fields)f:TextEditingController(text:(data['profile'] as Map?)?[f]?.toString()??'')};
 bool busy=false;
 String t(String bn,String en)=>widget.english?en:bn;
 @override void dispose(){for(final c in controllers.values)c.dispose();super.dispose();}
 Future<Directory> cvFolder()async{final d=await getApplicationSupportDirectory();return Directory('${d.path}/job-cv/${Uri.encodeComponent(store.scope)}').create(recursive:true);}
 Future<void> saveProfile()async{if(store.scope=='guest')return;data['profile']={for(final f in fields)f:controllers[f]!.text.trim()};await store.write(data);if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('প্রোফাইল ফোনে সংরক্ষিত।','Profile saved on this device.'))));}
 Future<void> pickCv()async{
  if(store.scope=='guest'||busy)return;setState(()=>busy=true);
  try{
   final result=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['pdf','docx'],allowMultiple:false,withData:false);
   if(result==null)return;final file=result.files.single;
   if(file.path==null||file.size>10*1024*1024)throw StateError('File unavailable or exceeds 10 MB');
   final dir=await cvFolder();final ext=file.extension?.toLowerCase();if(ext!='pdf'&&ext!='docx')throw StateError('Unsupported format');
   final name='cv-${DateTime.now().microsecondsSinceEpoch}.$ext';
   await File(file.path!).copy('${dir.path}/$name');
   final list=List<Map<String,dynamic>>.from((data['cvs'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)));
   list.add({'file':name,'name':file.name,'size':file.size});data['cvs']=list;await store.write(data);
  }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('PDF বা DOCX (সর্বোচ্চ ১০ MB) নির্বাচন করুন।','Choose PDF or DOCX up to 10 MB.'))));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> deleteCv(Map cv)async{
  final name=cv['file'].toString();if(!RegExp(r'^cv-[0-9]+\.(pdf|docx)$').hasMatch(name))return;
  final dir=await cvFolder(),file=File('${dir.path}/$name');if(await file.exists())await file.delete();
  data['cvs']=(data['cvs'] as List? ?? []).where((x)=>x['file']!=name).toList();await store.write(data);if(mounted)setState((){});
 }
 Future<void> clearPrivate()async{
  final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(t('স্থানীয় প্রোফাইল মুছবেন?','Delete local profile and CVs?')),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(t('বাতিল','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(t('মুছুন','Delete')))]));
  if(ok!=true||!mounted)return;final d=await cvFolder();await d.delete(recursive:true);data.remove('profile');data.remove('cvs');await store.write(data);if(mounted)setState((){for(final c in controllers.values)c.clear();});
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('আমার চাকরি','My jobs'))),body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
  Text(t('আবেদন প্রস্তুতি','Application workspace'),style:Theme.of(context).textTheme.headlineMedium),
  const SizedBox(height:8),Text(t('এই ফোনে ব্যক্তিগত তথ্য ও CV সংরক্ষণ করা হয়। কোনো নিয়োগদাতাকে স্বয়ংক্রিয়ভাবে পাঠানো হয় না।','Personal details and CVs stay on this device. Nothing is automatically sent to an employer.')),
  const SizedBox(height:20),
  if(store.scope=='guest')Text(t('প্রোফাইল ও CV সংরক্ষণ করতে অ্যাকাউন্টে লগইন করুন।','Sign in to save your private profile and CVs.'))else...[
   ExpansionTile(title:Text(t('আবেদনকারীর প্রোফাইল','Applicant profile')),initiallyExpanded:false,children:[
    for(final f in fields)Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:controllers[f],maxLength: f=='skills'||f=='experience'?500:100,maxLines:f=='skills'||f=='experience'?3:1,decoration:InputDecoration(labelText:widget.english?f:const {'name':'নাম','email':'ইমেইল','phone':'ফোন','education':'শিক্ষাগত যোগ্যতা','skills':'দক্ষতা','experience':'অভিজ্ঞতা'}[f]))),
    FilledButton(onPressed:saveProfile,child:Text(t('প্রোফাইল সংরক্ষণ','Save profile'))),
    TextButton(onPressed:()async{await Clipboard.setData(ClipboardData(text:fields.map((f)=>'$f: ${controllers[f]!.text}').join('\n')));if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('কপি হয়েছে। নিজে যাচাই করে ফর্মে ব্যবহার করুন।','Copied. Review before pasting into a form.'))));},child:Text(t('তথ্য কপি করুন','Copy details for manual entry')))
   ]),
   const SizedBox(height:12),Text(t('আমার CV','My CVs'),style:Theme.of(context).textTheme.titleLarge),
   for(final cv in (data['cvs'] as List? ?? []))Card(child:ListTile(leading:const Icon(Icons.description_outlined),title:Text(cv['name'].toString()),subtitle:Text('${((cv['size'] as num)/1024).round()} KB'),trailing:IconButton(tooltip:t('CV মুছুন','Delete CV'),icon:const Icon(Icons.delete_outline),onPressed:()=>deleteCv(cv as Map)))),
   OutlinedButton.icon(onPressed:busy?null:pickCv,icon:const Icon(Icons.upload_file),label:Text(t('CV যোগ করুন (PDF / DOCX)','Import CV (PDF / DOCX)'))),
   TextButton(onPressed:clearPrivate,child:Text(t('স্থানীয় ব্যক্তিগত তথ্য মুছুন','Clear local private data'))),
  ],
  const SizedBox(height:24),Text(t('সংরক্ষিত ও আবেদন ট্র্যাকার','Saved jobs & application tracker'),style:Theme.of(context).textTheme.titleLarge),
  Text(t('স্ট্যাটাস আপনার নিজের আপডেট; নিয়োগদাতার নিশ্চিতকরণ নয়।','Statuses are your own notes, not employer confirmations.')),
  const SizedBox(height:12),
  for(final job in store.jobs(data))Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text((job[widget.english?'titleEn':'titleBn']??'').toString(),style:Theme.of(context).textTheme.titleMedium),
   Text(job['company'].toString()),const SizedBox(height:8),
   DropdownButtonFormField<String>(initialValue:const ['saved','portal opened','submitted by me','interview','closed'].contains(job['status'])?job['status'] as String:'saved',isExpanded:true,items:const ['saved','portal opened','submitted by me','interview','closed'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(s)async{if(s==null)return;await store.status(job['id'].toString(),s);if(mounted)setState(()=>data=store.read());}),
   TextButton(onPressed:()async{final current=store.read();current['jobs']=store.jobs(current).where((j)=>j['id']!=job['id']).toList();await store.write(current);if(mounted)setState(()=>data=current);},child:Text(t('সরান','Remove')))
  ]))))
 ])));
}
Future<void> reviewJobApplication(BuildContext context,Map<String,dynamic> job,SharedPreferences prefs,bool english)async{
 String t(String bn,String en)=>english?en:bn;
 if(!DirectoryData.visible(job)){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('বিজ্ঞপ্তির মেয়াদ শেষ বা প্রকাশিত নয়।','This listing has expired or is unpublished.'))));return;}
 final raw=(job['applicationUrl']??'').toString();
 if(!allowedApplicationLink(raw)){
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('অনুমোদিত আবেদন পোর্টাল নেই। মূল বিজ্ঞপ্তি যাচাই করুন।','No approved application portal. Check the source listing.'))));return;
 }
 final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(t('আবেদনের আগে যাচাই করুন','Review before applying')),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text((job[english?'titleEn':'titleBn']??'').toString()),Text((job['company']??'').toString()),const SizedBox(height:12),Text(Uri.parse(raw).host),const SizedBox(height:12),Text(t('পোর্টালে যাওয়ার পর নিজে যোগ্যতা ও শর্ত যাচাই করুন। এই অ্যাপ আবেদন জমা দেয় না এবং CV পাঠায় না।','Verify eligibility and terms on the portal. This app does not submit an application or send your CV.'))])),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(t('বাতিল','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(t('পোর্টাল খুলুন','Open portal')))]));
 if(ok!=true||!context.mounted)return;
 final store=JobWorkspaceStore.current(prefs);await store.saveJob(job);
 try{if(await launchUrl(Uri.parse(raw),mode:LaunchMode.externalApplication)){await store.status(jobId(job),'portal opened');return;}}catch(_){}
 if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('পোর্টাল খোলা যায়নি।','Unable to open portal.'))));
}

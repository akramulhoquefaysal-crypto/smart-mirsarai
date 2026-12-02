import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'health_data.dart';

String healthText(bool en,String bn,String english)=>en?english:bn;
bool appointmentAvailable(Map<String,dynamic> row)=>healthVisible(row)&&confirmedHealth(row)&&row['kind']=='doctor'&&row['appointmentEnabled']==true&&hv(row,'appointmentProviderId').isNotEmpty&&hv(row,'schedule').isNotEmpty;
class AppointmentRequestPage extends StatefulWidget{
 final Map<String,dynamic> doctor;
 final bool english;
 const AppointmentRequestPage({super.key,required this.doctor,required this.english});
 @override State<AppointmentRequestPage> createState()=>_AppointmentRequestPageState();
}
class _AppointmentRequestPageState extends State<AppointmentRequestPage>{
 final name=TextEditingController(),phone=TextEditingController(),form=GlobalKey<FormState>();
 DateTime? day;bool adult=false,consent=false,busy=false;
 String t(String bn,String en)=>healthText(widget.english,bn,en);
 @override void dispose(){name.dispose();phone.dispose();super.dispose();}
 Future<void> send()async{
  if(busy||!adult||!consent||day==null||!form.currentState!.validate()||!appointmentAvailable(widget.doctor)||Firebase.apps.isEmpty)return;
  final user=FirebaseAuth.instance.currentUser;
  if(user==null||!user.emailVerified){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('যাচাইকৃত অ্যাকাউন্টে লগইন করুন','Sign in with a verified email'))));return;}
  setState(()=>busy=true);
  try{
   final db=FirebaseFirestore.instance;
   // No symptoms, diagnosis, date of birth, medical files or child's details.
   final id=hv(widget.doctor,'id'),provider=hv(widget.doctor,'appointmentProviderId');
   final ref=db.collection('healthAppointments').doc();
   await ref.set({'uid':user.uid,'doctorId':id,'providerId':provider,'requesterName':name.text.trim(),'phone':phone.text.trim(),'preferredDate':Timestamp.fromDate(DateTime.utc(day!.year,day!.month,day!.day,6)),'adultOrGuardian':true,'consent':true,'status':'requested','createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
   if(mounted){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('অনুরোধ জমা হয়েছে। অ্যাপয়েন্টমেন্ট নিশ্চিত হয়নি।','Request recorded. Appointment is not confirmed.'))));Navigator.pop(context);}
  }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('অনুরোধ পাঠানো যায়নি। পুনরায় চেষ্টা করুন বা প্রতিষ্ঠানে যোগাযোগ করুন।','Request not sent. Retry or contact the institution.'))));}finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('অ্যাপয়েন্টমেন্ট অনুরোধ','Appointment request'))),body:ListView(padding:const EdgeInsets.all(20),children:[
 Text(hv(widget.doctor,widget.english?'titleEn':'titleBn'),style:Theme.of(context).textTheme.headlineSmall),
 Text(hv(widget.doctor,'schedule')),const SizedBox(height:12),
 Text(t('শুধু অনুমোদিত প্রতিষ্ঠানে অনুরোধ পাঠানো যায়। নিশ্চিত স্লট নয়। রোগের বিবরণ বা শিশুর ব্যক্তিগত তথ্য দেবেন না।','Requests are only sent to participating institutions. This is not a confirmed slot. Do not enter clinical or child personal information.')),
 if(!appointmentAvailable(widget.doctor))Text(t('অনলাইন অনুরোধ এখন বন্ধ','Online requests are unavailable'))else Form(key:form,child:Column(children:[
  TextFormField(controller:name,maxLength:80,decoration:InputDecoration(labelText:t('প্রাপ্তবয়স্ক আবেদনকারী / অভিভাবকের নাম','Adult requester / guardian name')),validator:(v)=>(v??'').trim().isEmpty?t('নাম লিখুন','Required'):null),
  TextFormField(controller:phone,keyboardType:TextInputType.phone,maxLength:11,decoration:InputDecoration(labelText:t('আবেদনকারীর ফোন','Requester phone')),validator:(v)=>RegExp(r'^01[0-9]{9}$').hasMatch((v??'').trim())?null:t('সঠিক নম্বর লিখুন','Valid Bangladesh number required')),
  const SizedBox(height:10),OutlinedButton.icon(icon:const Icon(Icons.calendar_today),label:Text(day==null?t('পছন্দের তারিখ','Preferred date'):day!.toIso8601String().split('T').first),onPressed:()async{final now=DateTime.now();final d=await showDatePicker(context:context,initialDate:now.add(const Duration(days:1)),firstDate:DateTime(now.year,now.month,now.day),lastDate:now.add(const Duration(days:60)));if(d!=null&&mounted)setState(()=>day=d);}),
  CheckboxListTile(value:adult,onChanged:(v)=>setState(()=>adult=v==true),title:Text(t('আমি প্রাপ্তবয়স্ক আবেদনকারী অথবা শিশুর অভিভাবক','I am an adult requester or the child’s guardian'))),
  CheckboxListTile(value:consent,onChanged:(v)=>setState(()=>consent=v==true),title:Text(t('শুধু অনুমোদিত প্রতিষ্ঠানকে যোগাযোগের তথ্য দিতে সম্মত','I agree to share these contact details only with the participating institution'))),
  FilledButton(onPressed:busy||!adult||!consent?null:send,child:Text(t('অনুরোধ পাঠান','Send request')))
 ]))
 ]));
}
class HealthAppointmentsPage extends StatelessWidget{
 final bool english;final String? providerId;
 const HealthAppointmentsPage({super.key,required this.english,this.providerId});
 String t(String bn,String en)=>healthText(english,bn,en);
 @override Widget build(BuildContext context){
  final user=Firebase.apps.isEmpty?null:FirebaseAuth.instance.currentUser;
  if(user==null)return Scaffold(appBar:AppBar(title:Text(t('অ্যাপয়েন্টমেন্ট','Appointments'))),body:Center(child:Text(t('লগইন করুন','Sign in first'))));
  final query=FirebaseFirestore.instance.collection('healthAppointments').where(providerId==null?'uid':'providerId',isEqualTo:providerId??user.uid).limit(100);
  return Scaffold(appBar:AppBar(title:Text(t('অ্যাপয়েন্টমেন্ট অনুরোধ','Appointment requests')),actions:[if(providerId==null)FutureBuilder<IdTokenResult>(future:user.getIdTokenResult(),builder:(ctx,token){final p=token.data?.claims?['healthFacility'];return p is String&&p.isNotEmpty?IconButton(tooltip:t('প্রতিষ্ঠানের অনুরোধ','Institution requests'),onPressed:()=>Navigator.push(ctx,MaterialPageRoute(builder:(_)=>HealthAppointmentsPage(english:english,providerId:p))),icon:const Icon(Icons.assignment_outlined)):const SizedBox.shrink();})]),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:query.snapshots(includeMetadataChanges:true),builder:(context,s){
   if(s.hasError)return Center(child:Text(t('অনুমতি বা সংযোগ যাচাই করুন','Check permissions or connection')));
   if(!s.hasData)return const Center(child:CircularProgressIndicator());
   if(s.data!.metadata.isFromCache)return Center(child:Text(t('ব্যক্তিগত অনুরোধ দেখতে লাইভ সংযোগ প্রয়োজন','A live connection is required to view private requests')));
   if(s.data!.docs.isEmpty)return Center(child:Text(t('কোনো অনুরোধ নেই','No requests')));
   return ListView(padding:const EdgeInsets.all(20),children:[Text(t('শুধু প্রতিষ্ঠানের অনুমোদন পেলে নিশ্চিত। জরুরি সেবার বিকল্প নয়।','Only confirmed when approved by the participating institution. Not for emergencies.')),
   for(final d in s.data!.docs)Builder(builder:(context){final r=d.data(),status=hv(r,'status');return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('ID: '+d.id,style:Theme.of(context).textTheme.bodySmall),
    Text(t('অবস্থা: ','Status: ')+({'requested':t('অপেক্ষমাণ','Requested'),'approved':t('প্রতিষ্ঠান অনুমোদিত','Institution approved'),'declined':t('প্রত্যাখ্যাত','Declined'),'cancelled':t('বাতিল','Cancelled')}[status]??status),style:Theme.of(context).textTheme.titleMedium),
    if(r['preferredDate'] is Timestamp)Text((r['preferredDate'] as Timestamp).toDate().toUtc().toIso8601String().split('T').first),
    if(providerId!=null)Text(hv(r,'requesterName')+' · '+hv(r,'phone')),
    if(providerId==null&&(status=='requested'||status=='approved'))TextButton(onPressed:()async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(t('অনুরোধ বাতিল করবেন?','Cancel request?')),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(t('না','No'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(t('বাতিল','Cancel')))]));if(ok!=true||!context.mounted)return;try{await d.reference.update({'status':'cancelled','updatedAt':FieldValue.serverTimestamp()});}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Cancellation failed')));}},child:Text(t('বাতিল করুন','Cancel request'))),
    if(providerId!=null&&status=='requested')Wrap(spacing:8,children:[for(final next in ['approved','declined'])OutlinedButton(onPressed:()async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(next=='approved'?'Confirm actual appointment with institution?':'Decline request?'),content:const Text('Only approve after checking the actual clinician availability and arranging the appointment with the requester.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Back')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Confirm'))]));if(ok!=true||!context.mounted)return;try{await d.reference.update({'status':next,'updatedAt':FieldValue.serverTimestamp()});}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Update failed')));}},child:Text(next))]),
   ])));})
   ]);
  }));
 }
}

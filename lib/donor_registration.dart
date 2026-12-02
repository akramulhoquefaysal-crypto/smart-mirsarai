import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const donorAreas=<String,String>{
 'Karerhat':'করেরহাট','Hinguli':'হিঙ্গুলী','Jorarganj':'জোরারগঞ্জ','Dhum':'ধুম',
 'Osmanpur':'ওসমানপুর','Ichakhali':'ইছাখালী','Katachhara':'কাটাছরা','Durgapur':'দুর্গাপুর',
 'Mirsarai':'মীরসরাই','Mithanala':'মিঠানালা','Maghadia':'মঘাদিয়া','Khaiyachara':'খৈয়াছড়া',
 'Mayani':'মায়ানী','Haithkandi':'হাইতকান্দি','Wahedpur':'ওয়াহেদপুর','Saherkhali':'সাহেরখালী',
 'Baraiyarhat municipality':'বারইয়ারহাট পৌরসভা','Mirsarai municipality':'মীরসরাই পৌরসভা',
 'Other Chattogram':'চট্টগ্রামের অন্যান্য এলাকা'
};
const donorGroups=['A+','A-','B+','B-','AB+','AB-','O+','O-'];

class DonorRegistrationPage extends StatefulWidget{
 final bool english;
 const DonorRegistrationPage({super.key,required this.english});
 @override State<DonorRegistrationPage> createState()=>_DonorRegistrationPageState();
}
class _DonorRegistrationPageState extends State<DonorRegistrationPage>{
 final email=TextEditingController(),password=TextEditingController(),name=TextEditingController(),phone=TextEditingController(),village=TextEditingController();
 bool adult=false,consent=false,busy=false;
 String group='O+',message='';
 String? loadedUid;
 String t(String bn,String en)=>widget.english?en:bn;
 @override void dispose(){email.dispose();password.dispose();name.dispose();phone.dispose();village.dispose();super.dispose();}
 Future<void> run(Future<void> Function() fn) async{
  if(busy)return;
  setState((){busy=true;message='';});
  try{await fn();}on FirebaseAuthException catch(e){if(mounted)setState(()=>message=t('অ্যাকাউন্ট সমস্যা: ','Account error: ')+e.code);}
  on FirebaseException catch(e){if(mounted)setState(()=>message=t('সংযোগ সমস্যা: ','Connection error: ')+e.code);}
  catch(_){if(mounted)setState(()=>message=t('কাজটি সম্পন্ন হয়নি।','Action could not be completed.'));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> auth(bool create)=>run(() async{
  if(!adult)return;
  if(create){final result=await FirebaseAuth.instance.createUserWithEmailAndPassword(email:email.text.trim(),password:password.text);await result.user?.sendEmailVerification();}
  else{await FirebaseAuth.instance.signInWithEmailAndPassword(email:email.text.trim(),password:password.text);}
  if(mounted)password.clear();
 });
 Future<void> submit(User user)=>run(() async{
  if(!adult||!consent||name.text.trim().isEmpty||name.text.trim().length>80||village.text.trim().isEmpty||village.text.trim().length>60||!RegExp(r'^[^0-9০-৯,;/\\]+(r'^01[0-9]{9}$').hasMatch(phone.text.trim())){setState(()=>message=t('নাম, সঠিক ১১ সংখ্যার নম্বর ও সম্মতি দিন।','Enter a name, valid 11-digit phone and consent.'));return;}
  await user.reload();final current=FirebaseAuth.instance.currentUser;
  if(current==null||current.uid!=user.uid||!current.emailVerified){setState(()=>message=t('প্রথমে ইমেইল যাচাই করুন।','Verify your email first.'));return;}
  await current.getIdToken(true);
  await FirebaseFirestore.instance.collection('donorProfiles').doc(user.uid).set({
   'category':'Blood donation','titleBn':name.text.trim(),'titleEn':name.text.trim(),
   'phone':phone.text.trim(),'bloodGroup':group,'area':village.text.trim(),
   'locationBn':village.text.trim(),'locationEn':village.text.trim(),
   'adultConfirmed':true,'donorConsent':true,'published':false,
   'updatedAt':FieldValue.serverTimestamp()
  });
  if(mounted)setState(()=>message=t('তথ্য জমা হয়েছে। অ্যাডমিন পর্যালোচনার পর প্রকাশ হবে।','Submitted. An administrator must review before publication.'));
 });
 Future<void> withdraw(User user)=>run(() async{
  await FirebaseFirestore.instance.collection('donorProfiles').doc(user.uid).delete();
  if(mounted)setState((){name.clear();phone.clear();village.clear();consent=false;message=t('প্রোফাইল সরানো হয়েছে।','Profile removed.');});
 });
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('রক্তদাতা নিবন্ধন','Donor registration'))),body:Firebase.apps.isEmpty?Center(child:Text(t('Firebase সংযোগ নেই।','Firebase unavailable.'))):StreamBuilder<User?>(stream:FirebaseAuth.instance.userChanges(),builder:(context,s){
  final user=s.data;
  if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
  return ListView(padding:const EdgeInsets.all(20),children:[
   Text(t('নিজের তথ্য নিবন্ধন / আপডেট','Register or update your own profile'),style:Theme.of(context).textTheme.headlineSmall),
   const SizedBox(height:12),
   Text(t('শুধু ১৮ বছর বা তার বেশি বয়সী ব্যক্তি নিজের তথ্য দিতে পারবেন। রক্তদানের যোগ্যতা হাসপাতাল বা অনুমোদিত রক্তসেবা প্রতিষ্ঠান নির্ধারণ করবে।','Only adults aged 18 or older may submit their own details. A licensed blood service determines donation eligibility.')),
   CheckboxListTile(contentPadding:EdgeInsets.zero,value:adult,onChanged:busy?null:(v)=>setState(()=>adult=v==true),title:Text(t('আমার বয়স ১৮ বা তার বেশি','I am 18 or older'))),
   if(adult&&user==null)...[
    TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email')),
    TextField(controller:password,obscureText:true,decoration:InputDecoration(labelText:t('পাসওয়ার্ড','Password'))),
    const SizedBox(height:12),
    FilledButton(onPressed:busy?null:()=>auth(false),child:Text(t('লগইন','Sign in'))),
    OutlinedButton(onPressed:busy?null:()=>auth(true),child:Text(t('নতুন অ্যাকাউন্ট তৈরি','Create account')))
   ]else if(user!=null&&!user.emailVerified)...[
    Text(t('ইমেইল যাচাই করুন।','Verify your email.')),
    OutlinedButton(onPressed:busy?null:()=>run(()=>user.sendEmailVerification()),child:Text(t('যাচাই ইমেইল পাঠান','Send verification email'))),
    OutlinedButton(onPressed:busy?null:()=>run(() async{await user.reload();await FirebaseAuth.instance.currentUser?.getIdToken(true);}),child:Text(t('ইমেইল যাচাই করেছি','I have verified my email')))
   ]else if(user!=null)...[
    StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('donorProfiles').doc(user.uid).snapshots(),builder:(ctx,snapshot){
     if(snapshot.hasError)return Text(t('প্রোফাইল পড়া যায়নি। নতুন Security Rules পরীক্ষা করুন।','Could not read profile. Check deployed rules.'));
     if(!snapshot.hasData)return const LinearProgressIndicator();
     final data=snapshot.data!.data();
     if(loadedUid!=user.uid){loadedUid=user.uid;if(data!=null){name.text=data['titleBn']?.toString()??'';phone.text=data['phone']?.toString()??'';if(donorGroups.contains(data['bloodGroup']))group=data['bloodGroup'] as String;village.text=donorAreas.containsKey(data['area'])?'':(data['area']?.toString()??'');}}
     return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(data!=null)...[
       Text(data['published']==true?t('প্রোফাইল প্রকাশিত','Profile published'):t('পর্যালোচনার অপেক্ষায়','Pending review')),
       OutlinedButton.icon(onPressed:busy?null:()=>withdraw(user),icon:const Icon(Icons.delete_outline),label:Text(t('প্রোফাইল সরান','Remove profile')))
      ],
      if(adult)...[
       TextField(controller:name,maxLength:80,decoration:InputDecoration(labelText:t('নিজের নাম','Your name'))),
       TextField(controller:phone,maxLength:11,keyboardType:TextInputType.phone,decoration:InputDecoration(labelText:t('নিজের মোবাইল নম্বর','Your mobile number'))),
       DropdownButtonFormField<String>(value:group,decoration:InputDecoration(labelText:t('রক্তের গ্রুপ','Blood group')),items:donorGroups.map((g)=>DropdownMenuItem(value:g,child:Text(g))).toList(),onChanged:busy?null:(v)=>setState(()=>group=v!)),
       TextField(controller:village,maxLength:60,decoration:InputDecoration(labelText:t('গ্রামের নাম','Village name'),helperText:t('শুধু গ্রামের নাম, বাড়ির ঠিকানা নয়।','Village only, not a home address.'))),
       CheckboxListTile(contentPadding:EdgeInsets.zero,value:consent,onChanged:busy?null:(v)=>setState(()=>consent=v==true),title:Text(t('পর্যালোচনার পর আমার নাম, রক্তের গ্রুপ, নম্বর ও সাধারণ এলাকা সবার জন্য প্রকাশে সম্মত। চাইলে পরে সরাতে পারব।','I consent to public display of my name, blood group, phone and general area after review. I may remove it later.'))),
       FilledButton(onPressed:busy||!consent?null:()=>submit(user),child:Text(t('পর্যালোচনার জন্য জমা দিন','Submit for review')))
      ]
     ]);
    })
   ],
   if(user!=null)TextButton(onPressed:busy?null:()=>run(() async{await FirebaseAuth.instance.signOut();if(mounted)setState((){loadedUid=null;name.clear();phone.clear();consent=false;adult=false;});}),child:Text(t('লগআউট','Sign out'))),
   if(busy)const LinearProgressIndicator(),Text(message)
  ]);
 }));
}

class DonorReviewPage extends StatelessWidget{
 const DonorReviewPage({super.key});
 Future<void> change(BuildContext context,DocumentSnapshot<Map<String,dynamic>> doc,bool approve) async{
  try{
   await FirebaseFirestore.instance.runTransaction((tx)async{
    final fresh=await tx.get(doc.reference);
    if(!fresh.exists||fresh.data()?['updatedAt']!=doc.data()?['updatedAt'])throw StateError('Profile changed; review again');
    tx.update(doc.reference,{'published':approve,'updatedAt':FieldValue.serverTimestamp()});
   });
  }catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Unable to update. Refresh and review again.')));}
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Donor review')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('donorProfiles').snapshots(),builder:(ctx,s){
  if(s.hasError)return const Center(child:Text('Administrator permission required.'));
  if(!s.hasData)return const Center(child:CircularProgressIndicator());
  return ListView(children:[
   const Padding(padding:EdgeInsets.all(16),child:Text('Authorized adult administrators only. Confirm adult status, identity, phone ownership, blood group and explicit consent before approval.')),
   for(final d in s.data!.docs)Card(child:ListTile(title:Text(d.data()['titleBn'].toString()),subtitle:Text('${d.data()['bloodGroup']} · ${d.data()['locationBn']}\n${d.data()['phone']} · ${d.data()['published']==true?'Published':'Pending'}'),trailing:TextButton(onPressed:()async{
     final publish=d.data()['published']!=true;
     if(!publish){await change(context,d,false);return;}
     final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Approve this adult donor?'),content:const Text('Approve only after confirming adult status, phone ownership, blood group and explicit public consent.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Approve confirmed donor'))]));
     if(ok==true&&context.mounted)await change(context,d,true);
   },child:Text(d.data()['published']==true?'Unpublish':'Review'))))
  ]);
 }));
}
).hasMatch(village.text.trim())||!RegExp(r'^01[0-9]{9}$').hasMatch(phone.text.trim())){setState(()=>message=t('নাম, সঠিক ১১ সংখ্যার নম্বর ও সম্মতি দিন।','Enter a name, valid 11-digit phone and consent.'));return;}
  await user.reload();final current=FirebaseAuth.instance.currentUser;
  if(current==null||current.uid!=user.uid||!current.emailVerified){setState(()=>message=t('প্রথমে ইমেইল যাচাই করুন।','Verify your email first.'));return;}
  await current.getIdToken(true);
  await FirebaseFirestore.instance.collection('donorProfiles').doc(user.uid).set({
   'category':'Blood donation','titleBn':name.text.trim(),'titleEn':name.text.trim(),
   'phone':phone.text.trim(),'bloodGroup':group,'area':area,
   'locationBn':donorAreas[area]!+', চট্টগ্রাম','locationEn':area+', Chattogram',
   'adultConfirmed':true,'donorConsent':true,'published':false,
   'updatedAt':FieldValue.serverTimestamp()
  });
  if(mounted)setState(()=>message=t('তথ্য জমা হয়েছে। অ্যাডমিন পর্যালোচনার পর প্রকাশ হবে।','Submitted. An administrator must review before publication.'));
 });
 Future<void> withdraw(User user)=>run(() async{
  await FirebaseFirestore.instance.collection('donorProfiles').doc(user.uid).delete();
  if(mounted)setState((){name.clear();phone.clear();consent=false;message=t('প্রোফাইল সরানো হয়েছে।','Profile removed.');});
 });
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('রক্তদাতা নিবন্ধন','Donor registration'))),body:Firebase.apps.isEmpty?Center(child:Text(t('Firebase সংযোগ নেই।','Firebase unavailable.'))):StreamBuilder<User?>(stream:FirebaseAuth.instance.userChanges(),builder:(context,s){
  final user=s.data;
  if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
  return ListView(padding:const EdgeInsets.all(20),children:[
   Text(t('নিজের তথ্য নিবন্ধন / আপডেট','Register or update your own profile'),style:Theme.of(context).textTheme.headlineSmall),
   const SizedBox(height:12),
   Text(t('শুধু ১৮ বছর বা তার বেশি বয়সী ব্যক্তি নিজের তথ্য দিতে পারবেন। রক্তদানের যোগ্যতা হাসপাতাল বা অনুমোদিত রক্তসেবা প্রতিষ্ঠান নির্ধারণ করবে।','Only adults aged 18 or older may submit their own details. A licensed blood service determines donation eligibility.')),
   CheckboxListTile(contentPadding:EdgeInsets.zero,value:adult,onChanged:busy?null:(v)=>setState(()=>adult=v==true),title:Text(t('আমার বয়স ১৮ বা তার বেশি','I am 18 or older'))),
   if(adult&&user==null)...[
    TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email')),
    TextField(controller:password,obscureText:true,decoration:InputDecoration(labelText:t('পাসওয়ার্ড','Password'))),
    const SizedBox(height:12),
    FilledButton(onPressed:busy?null:()=>auth(false),child:Text(t('লগইন','Sign in'))),
    OutlinedButton(onPressed:busy?null:()=>auth(true),child:Text(t('নতুন অ্যাকাউন্ট তৈরি','Create account')))
   ]else if(user!=null&&!user.emailVerified)...[
    Text(t('ইমেইল যাচাই করুন।','Verify your email.')),
    OutlinedButton(onPressed:busy?null:()=>run(()=>user.sendEmailVerification()),child:Text(t('যাচাই ইমেইল পাঠান','Send verification email'))),
    OutlinedButton(onPressed:busy?null:()=>run(() async{await user.reload();await FirebaseAuth.instance.currentUser?.getIdToken(true);}),child:Text(t('ইমেইল যাচাই করেছি','I have verified my email')))
   ]else if(user!=null)...[
    StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('donorProfiles').doc(user.uid).snapshots(),builder:(ctx,snapshot){
     if(snapshot.hasError)return Text(t('প্রোফাইল পড়া যায়নি। নতুন Security Rules পরীক্ষা করুন।','Could not read profile. Check deployed rules.'));
     if(!snapshot.hasData)return const LinearProgressIndicator();
     final data=snapshot.data!.data();
     if(loadedUid!=user.uid){loadedUid=user.uid;if(data!=null){name.text=data['titleBn']?.toString()??'';phone.text=data['phone']?.toString()??'';if(donorGroups.contains(data['bloodGroup']))group=data['bloodGroup'] as String;if(donorAreas.containsKey(data['area']))area=data['area'] as String;}}
     return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(data!=null)...[
       Text(data['published']==true?t('প্রোফাইল প্রকাশিত','Profile published'):t('পর্যালোচনার অপেক্ষায়','Pending review')),
       OutlinedButton.icon(onPressed:busy?null:()=>withdraw(user),icon:const Icon(Icons.delete_outline),label:Text(t('প্রোফাইল সরান','Remove profile')))
      ],
      if(adult)...[
       TextField(controller:name,maxLength:80,decoration:InputDecoration(labelText:t('নিজের নাম','Your name'))),
       TextField(controller:phone,maxLength:11,keyboardType:TextInputType.phone,decoration:InputDecoration(labelText:t('নিজের মোবাইল নম্বর','Your mobile number'))),
       DropdownButtonFormField<String>(value:group,decoration:InputDecoration(labelText:t('রক্তের গ্রুপ','Blood group')),items:donorGroups.map((g)=>DropdownMenuItem(value:g,child:Text(g))).toList(),onChanged:busy?null:(v)=>setState(()=>group=v!)),
       DropdownButtonFormField<String>(value:area,isExpanded:true,decoration:InputDecoration(labelText:t('এলাকা / ইউনিয়ন','Area / union')),items:donorAreas.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(widget.english?e.key:e.value))).toList(),onChanged:busy?null:(v)=>setState(()=>area=v!)),
       CheckboxListTile(contentPadding:EdgeInsets.zero,value:consent,onChanged:busy?null:(v)=>setState(()=>consent=v==true),title:Text(t('পর্যালোচনার পর আমার নাম, রক্তের গ্রুপ, নম্বর ও সাধারণ এলাকা সবার জন্য প্রকাশে সম্মত। চাইলে পরে সরাতে পারব।','I consent to public display of my name, blood group, phone and general area after review. I may remove it later.'))),
       FilledButton(onPressed:busy||!consent?null:()=>submit(user),child:Text(t('পর্যালোচনার জন্য জমা দিন','Submit for review')))
      ]
     ]);
    })
   ],
   if(user!=null)TextButton(onPressed:busy?null:()=>run(() async{await FirebaseAuth.instance.signOut();if(mounted)setState((){loadedUid=null;name.clear();phone.clear();consent=false;adult=false;});}),child:Text(t('লগআউট','Sign out'))),
   if(busy)const LinearProgressIndicator(),Text(message)
  ]);
 }));
}

class DonorReviewPage extends StatelessWidget{
 const DonorReviewPage({super.key});
 Future<void> change(BuildContext context,DocumentSnapshot<Map<String,dynamic>> doc,bool approve) async{
  try{
   await FirebaseFirestore.instance.runTransaction((tx)async{
    final fresh=await tx.get(doc.reference);
    if(!fresh.exists||fresh.data()?['updatedAt']!=doc.data()?['updatedAt'])throw StateError('Profile changed; review again');
    tx.update(doc.reference,{'published':approve,'updatedAt':FieldValue.serverTimestamp()});
   });
  }catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Unable to update. Refresh and review again.')));}
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Donor review')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('donorProfiles').snapshots(),builder:(ctx,s){
  if(s.hasError)return const Center(child:Text('Administrator permission required.'));
  if(!s.hasData)return const Center(child:CircularProgressIndicator());
  return ListView(children:[
   const Padding(padding:EdgeInsets.all(16),child:Text('Authorized adult administrators only. Confirm adult status, identity, phone ownership, blood group and explicit consent before approval.')),
   for(final d in s.data!.docs)Card(child:ListTile(title:Text(d.data()['titleBn'].toString()),subtitle:Text('${d.data()['bloodGroup']} · ${d.data()['locationBn']}\n${d.data()['phone']} · ${d.data()['published']==true?'Published':'Pending'}'),trailing:TextButton(onPressed:()async{
     final publish=d.data()['published']!=true;
     if(!publish){await change(context,d,false);return;}
     final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Approve this adult donor?'),content:const Text('Approve only after confirming adult status, phone ownership, blood group and explicit public consent.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Approve confirmed donor'))]));
     if(ok==true&&context.mounted)await change(context,d,true);
   },child:Text(d.data()['published']==true?'Unpublish':'Review'))))
  ]);
 }));
}

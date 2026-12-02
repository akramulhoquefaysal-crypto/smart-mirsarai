import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'directory.dart';
import 'healthcare_admin.dart';
import 'transport_admin.dart';
import 'donor_import.dart';
import 'donor_registration.dart';

class AdminPage extends StatefulWidget {
  final List<String> categories;
  const AdminPage({super.key, required this.categories});
  @override State<AdminPage> createState()=>_AdminPageState();
}
class _AdminPageState extends State<AdminPage> {
  final email=TextEditingController(), password=TextEditingController();
  bool busy=false,donorOnly=false;
  String? tokenUid;
  Future<IdTokenResult>? adminToken;
  String error='';
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
  Future<void> login() async {
    setState((){busy=true;error='';});
    try{await FirebaseAuth.instance.signInWithEmailAndPassword(email:email.text.trim(),password:password.text);}
    on FirebaseAuthException {if(mounted)setState(()=>error='Sign-in failed. Check credentials and account permissions.');}
    finally {if(mounted)setState(()=>busy=false);}
  }
  Future<void> importStarter() async {
    if(busy)return;
    setState(()=>busy=true);
    try {
      final db=FirebaseFirestore.instance;
      final rows=await DirectoryData.seed;
      final config=db.collection('directoryConfig').doc('status');
      await db.runTransaction((tx) async {
        final status=await tx.get(config);
        if(status.data()?['initialized']==true)return;
        if(rows.length>400)throw StateError('Seed batch too large');
        final refs=rows.map((r)=>db.collection('listings').doc(r['id'].toString())).toList();
        final existing=<DocumentSnapshot<Map<String,dynamic>>>[];
        for(final ref in refs){existing.add(await tx.get(ref));}
        for(var i=0;i<rows.length;i++){
          if(existing[i].exists)continue;
          final r=rows[i];
          final expiry=DateTime.tryParse((r['expiresAt']??'').toString());
          tx.set(refs[i],{for(final k in ['category','titleBn','titleEn','descriptionBn','descriptionEn','sourceUrl','checkedOn']) k:r[k], 'published':DirectoryData.visible(r),'expiresAt':expiry==null?null:Timestamp.fromDate(expiry),'updatedAt':FieldValue.serverTimestamp()});
        }
        tx.set(config,{'initialized':true,'updatedAt':FieldValue.serverTimestamp()});
      });
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Starter directory initialized.')));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Import failed. Check connection and deployed rules.')));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> edit([DocumentSnapshot<Map<String,dynamic>>? doc]) async {
    final data=doc?.data()??{};
    final fields=['titleBn','titleEn','descriptionBn','descriptionEn','sourceUrl','subcategory','company','vacancies','experience','qualification','salary','locationBn','locationEn','eiin','schoolCode','mapQuery','routeBn','routeEn','imageUrl','imageCredit','imageSourceUrl','sourceType','applicationUrl','phone','bloodGroup'];
    final c={for(final k in fields) k:TextEditingController(text:(data[k]??'').toString())};
    String category=widget.categories.contains(data['category'])?data['category']:widget.categories.first;
    bool published=data['published']==true;
    bool consent=data['donorConsent']==true,adult=data['adultConfirmed']==true;
    DateTime? expiry=data['expiresAt'] is Timestamp?(data['expiresAt'] as Timestamp).toDate():null;
    final form=GlobalKey<FormState>();
    final route=DialogRoute<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setLocal)=>AlertDialog(
      title:Text(doc==null?'New listing':'Edit listing'),
      content:SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:category,isExpanded:true,items:widget.categories.map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setLocal(()=>category=v!)),
        for(final k in fields.where((k)=> !['bloodGroup','phone'].contains(k) || k=='phone' || category=='Blood donation')) TextFormField(controller:c[k],decoration:InputDecoration(labelText:k),maxLines:k.startsWith('description')?3:1,validator:(v)=>k=='titleBn'&&(v??'').trim().isEmpty?'Required':null),
        if(category=='Jobs') TextButton(onPressed:() async {final now=DateTime.now();final d=await showDatePicker(context:ctx,firstDate:DateTime(now.year,now.month,now.day),lastDate:now.add(const Duration(days:730)),initialDate:expiry!=null&&expiry!.isAfter(now)&&expiry!.isBefore(now.add(const Duration(days:730)))?expiry!:now);if(d!=null&&ctx.mounted)setLocal(()=>expiry=DateTime.utc(d.year,d.month,d.day,17,59,59));},child:Text(expiry==null?'Set Bangladesh application deadline':'Deadline: ${expiry!.toUtc().add(const Duration(hours:6)).toIso8601String().substring(0,10)}')),
        SwitchListTile(title:const Text('Publish verified public information'),value:published,onChanged:(v)=>setLocal(()=>published=v)),
        if(category=='Blood donation')...[
          const Text('For individual donor profiles: obtain explicit adult consent to publish name, blood group, area and phone. Do not enter exact home addresses or private patient data. Remove promptly on withdrawal.'),
          CheckboxListTile(value:adult,onChanged:(v)=>setLocal(()=>adult=v==true),title:const Text('Confirmed adult donor')),
          CheckboxListTile(value:consent,onChanged:(v)=>setLocal(()=>consent=v==true),title:const Text('Recorded explicit public contact consent'))
        ]
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:(){if(form.currentState!.validate() && (category!='Blood donation'||(c['bloodGroup']!.text.trim().isEmpty&&c['phone']!.text.trim().isEmpty)||(adult&&consent&&['A+','A-','B+','B-','AB+','AB-','O+','O-'].contains(c['bloodGroup']!.text.trim()))) && (!published || category!='Jobs' || (expiry!=null && expiry!.isAfter(DateTime.now()))))Navigator.pop(ctx,{'category':category,'published':published,'expiresAt':category=='Jobs'&&expiry!=null?Timestamp.fromDate(expiry!):null,'checkedOn':DateTime.now().toIso8601String().substring(0,10),'donorConsent':category=='Blood donation'&&consent,'adultConfirmed':category=='Blood donation'&&adult,for(final k in fields) k:k=='bloodGroup'&&category!='Blood donation'?'':c[k]!.text.trim()});},child:const Text('Save'))]
    )));
    final result=await Navigator.of(context,rootNavigator:true).push(route);
    // A popped route still owns its text fields during the exit animation.
    await route.completed;
    for(final controller in c.values){controller.dispose();}
    if(!mounted)return;
    if(result==null)return;
    try{
      final collection=FirebaseFirestore.instance.collection('listings');
      if(doc==null){await collection.add({...result,'updatedAt':FieldValue.serverTimestamp()});}
      else {await doc.reference.update({...result,'updatedAt':FieldValue.serverTimestamp()});}
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Save failed. Verify admin permissions.')));}
  }
  Future<void> publishDonor(DocumentSnapshot<Map<String,dynamic>> doc) async {
    final data=doc.data();if(data==null||data['category']!='Blood donation'||data['adultConfirmed']!=true||data['donorConsent']!=true)return;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Publish reviewed donor?'),content:const Text('Confirm adult status, approved contact, blood group and village. This contact will be publicly visible.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Publish'))]));
    if(ok!=true||!mounted)return;
    try{await FirebaseFirestore.instance.runTransaction((tx) async {final fresh=await tx.get(doc.reference);if(fresh.data()?['updatedAt']!=data['updatedAt'])throw StateError('Record changed');tx.update(doc.reference,{'published':true,'updatedAt':FieldValue.serverTimestamp()});});if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Donor published.')));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Publish failed. Check record and permissions.')));}
  }
  Future<void> remove(DocumentSnapshot<Map<String,dynamic>> doc) async {
    final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Delete listing?'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));
    if(confirmed!=true)return;
    try{await doc.reference.delete();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Delete failed.')));}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Admin dashboard')),body:StreamBuilder<User?>(stream:FirebaseAuth.instance.authStateChanges(),builder:(context,s){
    if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
    final user=s.data;
    if(user==null)return Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:ListView(shrinkWrap:true,padding:const EdgeInsets.all(24),children:[
      const Text('Authorized administrators only'),
      TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email')),
      TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Password')),
      const SizedBox(height:16),FilledButton(onPressed:busy?null:login,child:Text(busy?'Signing in…':'Sign in')),Text(error)
    ])));
    if(tokenUid!=user.uid){tokenUid=user.uid;adminToken=user.getIdTokenResult(true);}
    return FutureBuilder<IdTokenResult>(future:adminToken,builder:(context,token){
      if(token.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(token.data?.claims?['admin']!=true)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('Administrator permission required.'),TextButton(onPressed:()=>FirebaseAuth.instance.signOut(),child:const Text('Sign out'))]));
      return Column(children:[
        Padding(padding:const EdgeInsets.all(16),child:Wrap(spacing:12,children:[FilledButton.icon(onPressed:()=>edit(),icon:const Icon(Icons.add),label:const Text('New listing')),OutlinedButton(onPressed:busy?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const DonorImportPage())),child:const Text('Import donors')),OutlinedButton(onPressed:busy?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const DonorReviewPage())),child:const Text('Review donor registrations')),OutlinedButton(onPressed:busy?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const HealthcareAdminPage())),child:const Text('Healthcare management')),OutlinedButton(onPressed:busy?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const TransportAdminPage())),child:const Text('Transport management')),OutlinedButton(onPressed:busy?null:importStarter,child:const Text('Initialize starter directory')),TextButton(onPressed:()=>FirebaseAuth.instance.signOut(),child:const Text('Sign out'))])),
        SwitchListTile(title:const Text('Show donor drafts only'),value:donorOnly,onChanged:(v)=>setState(()=>donorOnly=v)),
        Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('listings').snapshots(),builder:(context,list){
          if(list.hasError)return const Center(child:Text('Cannot read listings. Verify security rules.'));
          if(!list.hasData)return const Center(child:CircularProgressIndicator());
          final docs=list.data!.docs.where((d)=>!donorOnly||(d.data()['category']=='Blood donation'&&d.data()['published']!=true)).toList();
          if(docs.isEmpty)return const Center(child:Text('No listings yet.'));
          return ListView.builder(itemCount:docs.length,itemBuilder:(context,i){final d=docs[i];return ListTile(title:Text((d.data()['titleBn']??'').toString()),subtitle:Text('${d.data()['category']} · ${d.data()['published']==true?'Published':'Draft'}'),onTap:()=>edit(d),trailing:d.data()['category']=='Blood donation'&&d.data()['published']!=true&&d.data()['adultConfirmed']==true&&d.data()['donorConsent']==true?TextButton(onPressed:()=>publishDonor(d),child:const Text('Publish')):IconButton(icon:const Icon(Icons.delete_outline),onPressed:()=>remove(d)));});
        }))
      ]);
    });
  }));
}

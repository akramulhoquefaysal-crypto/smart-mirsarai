import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminPage extends StatefulWidget {
  final List<String> categories;
  const AdminPage({super.key, required this.categories});
  @override State<AdminPage> createState()=>_AdminPageState();
}
class _AdminPageState extends State<AdminPage> {
  final email=TextEditingController(), password=TextEditingController();
  bool busy=false;
  String error='';
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
  Future<void> login() async {
    setState((){busy=true;error='';});
    try{await FirebaseAuth.instance.signInWithEmailAndPassword(email:email.text.trim(),password:password.text);}
    on FirebaseAuthException {if(mounted)setState(()=>error='Sign-in failed. Check credentials and account permissions.');}
    finally {if(mounted)setState(()=>busy=false);}
  }
  Future<void> edit([DocumentSnapshot<Map<String,dynamic>>? doc]) async {
    final data=doc?.data()??{};
    final fields=['titleBn','titleEn','descriptionBn','descriptionEn','sourceUrl'];
    final c={for(final k in fields) k:TextEditingController(text:(data[k]??'').toString())};
    String category=widget.categories.contains(data['category'])?data['category']:widget.categories.first;
    bool published=data['published']==true;
    final form=GlobalKey<FormState>();
    final result=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setLocal)=>AlertDialog(
      title:Text(doc==null?'New listing':'Edit listing'),
      content:SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:category,isExpanded:true,items:widget.categories.map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setLocal(()=>category=v!)),
        for(final k in fields) TextFormField(controller:c[k],decoration:InputDecoration(labelText:k),maxLines:k.startsWith('description')?3:1,validator:(v)=>k=='titleBn'&&(v??'').trim().isEmpty?'Required':null),
        SwitchListTile(title:const Text('Publish verified public information'),value:published,onChanged:(v)=>setLocal(()=>published=v)),
        const Text('Never enter private health data, personal donor contacts or credentials.')
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:(){if(form.currentState!.validate())Navigator.pop(ctx,{'category':category,'published':published,for(final k in fields) k:c[k]!.text.trim()});},child:const Text('Save'))]
    )));
    for(final controller in c.values){controller.dispose();}
    if(result==null)return;
    try{
      final collection=FirebaseFirestore.instance.collection('listings');
      if(doc==null){await collection.add({...result,'updatedAt':FieldValue.serverTimestamp()});}
      else {await doc.reference.update({...result,'updatedAt':FieldValue.serverTimestamp()});}
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Save failed. Verify admin permissions.')));}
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
    return FutureBuilder<IdTokenResult>(future:user.getIdTokenResult(true),builder:(context,token){
      if(token.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(token.data?.claims?['admin']!=true)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('Administrator permission required.'),TextButton(onPressed:()=>FirebaseAuth.instance.signOut(),child:const Text('Sign out'))]));
      return Column(children:[
        Padding(padding:const EdgeInsets.all(16),child:Wrap(spacing:12,children:[FilledButton.icon(onPressed:()=>edit(),icon:const Icon(Icons.add),label:const Text('New listing')),TextButton(onPressed:()=>FirebaseAuth.instance.signOut(),child:const Text('Sign out'))])),
        Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('listings').snapshots(),builder:(context,list){
          if(list.hasError)return const Center(child:Text('Cannot read listings. Verify security rules.'));
          if(!list.hasData)return const Center(child:CircularProgressIndicator());
          final docs=list.data!.docs;
          if(docs.isEmpty)return const Center(child:Text('No listings yet.'));
          return ListView.builder(itemCount:docs.length,itemBuilder:(context,i){final d=docs[i];return ListTile(title:Text((d.data()['titleBn']??'').toString()),subtitle:Text('${d.data()['category']} · ${d.data()['published']==true?'Published':'Draft'}'),onTap:()=>edit(d),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()=>remove(d)));});
        }))
      ]);
    });
  }));
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'transport_data.dart';

class TransportAdminPage extends StatefulWidget{
 const TransportAdminPage({super.key});
 @override State<TransportAdminPage> createState()=>_TransportAdminPageState();
}
class _TransportAdminPageState extends State<TransportAdminPage>{
 final db=FirebaseFirestore.instance;
 late final Future<IdTokenResult?> token=FirebaseAuth.instance.currentUser?.getIdTokenResult(true)??Future.value(null);
 String search='';bool missing=false,importing=false;
 final fields=['titleBn','titleEn','fromBn','fromEn','toBn','toEn','operator','locationBn','locationEn','stops','distance','travelTime','hours','firstLast','phone','sourceUrl','extraSourceUrl','facebook','sourceType','checkedOn','fareSource','fareDate','notesBn','notesEn'];
 Future<void> importSeed()async{
  if(importing)return;
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Import researched transport directory?'),content:const Text('Create missing records only. Existing records are never overwritten. Fares remain user-provided, pending confirmation.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Import'))]));
  if(ok!=true||!mounted)return;
  setState(()=>importing=true);
  try{
   final uid=FirebaseAuth.instance.currentUser!.uid,marker=db.collection('transportConfig').doc('v1'),rows=await TransportData.seed;
   if((await marker.get(const GetOptions(source:Source.server))).exists)throw StateError('Already initialized');
   if(rows.length!=30||rows.any((r)=>!transportValid(r)))throw StateError('Invalid seed');
   for(final row in rows){
    final ref=db.collection('transportDirectory').doc(tv(row,'id')),audit=ref.collection('audit').doc();
    await db.runTransaction((tx)async{final current=await tx.get(ref);if(current.exists)return;
     final clean=Map<String,dynamic>.from(row)..remove('id');
     tx.set(ref,{...clean,'updatedAt':FieldValue.serverTimestamp(),'auditId':audit.id});
     tx.set(audit,{'action':'import','actor':uid,'before':<String,dynamic>{},'after':clean,'at':FieldValue.serverTimestamp()});
    });
   }
   await db.runTransaction((tx)async{final m=await tx.get(marker);if(!m.exists)tx.set(marker,{'version':1,'completedAt':FieldValue.serverTimestamp(),'seedCount':rows.length});});
   if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Transport import completed. Existing edits retained.')));
  }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Import unavailable, already initialized or interrupted. Check rules; safe to retry before marker creation.')));}
  finally{if(mounted)setState(()=>importing=false);}
 }
 Future<void> edit(List<QueryDocumentSnapshot<Map<String,dynamic>>> existing,[DocumentSnapshot<Map<String,dynamic>>? doc])async{
  final original=doc?.data()??{},c={for(final k in fields)k:TextEditingController(text:tv(original,k))};
  final lo=TextEditingController(text:tv(original,'fareMin')),hi=TextEditingController(text:tv(original,'fareMax'));
  String type=tv(original,'recordType').isEmpty?'route':tv(original,'recordType'),mode=transportModes.containsKey(original['mode'])?tv(original,'mode'):'local_bus';
  String status=transportStatuses.contains(original['verification'])?tv(original,'verification'):'Pending Confirmation',fareStatus=transportFieldStatuses.contains(original['fareStatus'])?tv(original,'fareStatus'):'Unknown',phoneStatus=transportFieldStatuses.contains(original['phoneStatus'])?tv(original,'phoneStatus'):'Unknown';
  bool published=original['published']==true,active=doc==null||original['active']==true,reviewed=false;
  String error='';
  final form=GlobalKey<FormState>();
  final route=DialogRoute<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,local){
   Widget dropdown(String label,String value,List<String> values,ValueChanged<String?> change)=>DropdownButtonFormField<String>(initialValue:value,isExpanded:true,decoration:InputDecoration(labelText:label),items:values.map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:change);
   return AlertDialog(title:Text(doc==null?'New transport record':'Edit transport record'),content:SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
    dropdown('Record type',type,['route','operator'],(v)=>local(()=>type=v!)),dropdown('Mode',mode,transportModes.keys.toList(),(v)=>local(()=>mode=v!)),dropdown('Route / operator status',status,transportStatuses,(v)=>local(()=>status=v!)),
    for(final k in fields)if(type=='route'||!['fromBn','fromEn','toBn','toEn','stops','distance','travelTime','fareSource','fareDate'].contains(k))Padding(padding:const EdgeInsets.only(bottom:8),child:TextFormField(controller:c[k],maxLines:k.startsWith('notes')?2:1,decoration:InputDecoration(labelText:k),validator:(v){final x=(v??'').trim();if(['titleBn','titleEn','sourceType','checkedOn'].contains(k)&&x.isEmpty)return 'Required';if((k.endsWith('Url')||k=='facebook')&&x.isNotEmpty&&transportSource(x)==null)return 'HTTPS link required';if(x.length>1500)return 'Too long';return null;})),
    if(type=='route')...[
     TextFormField(controller:lo,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Minimum fare (BDT; blank if unknown)')),
     TextFormField(controller:hi,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Maximum fare (same amount if fixed)')),
     dropdown('Fare verification',fareStatus,transportFieldStatuses,(v)=>local(()=>fareStatus=v!))
    ],
    dropdown('Business contact verification',phoneStatus,transportFieldStatuses,(v)=>local(()=>phoneStatus=v!)),
    SwitchListTile(title:const Text('Publish'),value:published,onChanged:(v)=>local(()=>published=v)),
    SwitchListTile(title:const Text('Active route / listing'),value:active,onChanged:(v)=>local(()=>active=v)),
    const Text('No guessed fares, stops or times. Two distinct reliable sources are required to mark fares or public business contacts Verified / Cross-Checked. Do not enter private driver numbers.'),
    CheckboxListTile(title:const Text('I reviewed the source fields and verification status'),value:reviewed,onChanged:(v)=>local(()=>reviewed=v==true)),
    if(error.isNotEmpty)Text(error,style:TextStyle(color:Theme.of(ctx).colorScheme.error)),
   ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:(){
    if(!form.currentState!.validate()||!reviewed){local(()=>error='Review the fields and confirm source review.');return;}
    final a=num.tryParse(lo.text.trim()),b=num.tryParse(hi.text.trim());
    if(type=='route'&&((lo.text.trim().isNotEmpty&&a==null)||(hi.text.trim().isNotEmpty&&b==null))){local(()=>error='Invalid fare.');return;}
    final r=<String,dynamic>{for(final k in fields)k:c[k]!.text.trim(),'recordType':type,'mode':mode,'verification':status,'fareMin':type=='route'?a:null,'fareMax':type=='route'?b:null,'fareStatus':type=='route'?fareStatus:'Unknown','phoneStatus':phoneStatus,'published':published,'active':active};
    if(type=='operator'){for(final k in ['fromBn','fromEn','toBn','toEn','stops','distance','travelTime','fareSource','fareDate'])r[k]='';}
    if(!transportValid(r)||!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(tv(r,'checkedOn'))||(['Verified','Cross-Checked'].contains(fareStatus)||['Verified','Cross-Checked'].contains(phoneStatus))&&tv(r,'sourceUrl')==tv(r,'extraSourceUrl')||published&&tv(r,'phone').isNotEmpty&&transportPhone({...r,'active':true})==null){local(()=>error='Invalid record: check source, fare range, dates and contact evidence.');return;}
    if(existing.any((d)=>d.id!=doc?.id&&transportKey(d.data())==transportKey(r))){local(()=>error='Possible duplicate. Edit the existing record.');return;}
    Navigator.pop(ctx,r);
   },child:const Text('Save'))]);
  }));
  final result=await Navigator.of(context,rootNavigator:true).push(route);await route.completed;for(final controller in [...c.values,lo,hi])controller.dispose();
  if(!mounted||result==null)return;
  try{final ref=doc?.reference??db.collection('transportDirectory').doc(),audit=ref.collection('audit').doc(),uid=FirebaseAuth.instance.currentUser!.uid;
   await db.runTransaction((tx)async{final fresh=await tx.get(ref);if(doc!=null&&fresh.data()?['updatedAt']!=original['updatedAt'])throw StateError('Record changed');tx.set(ref,{...result,'updatedAt':FieldValue.serverTimestamp(),'auditId':audit.id});tx.set(audit,{'action':doc==null?'create':'edit','actor':uid,'before':fresh.data()??{},'after':result,'at':FieldValue.serverTimestamp()});});
   if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Transport record saved')));
  }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Save failed. Check live rules and permissions.')));}
 }
 Future<void> archive(DocumentSnapshot<Map<String,dynamic>> doc)async{
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Archive record?'),content:const Text('Removes the record from the public directory; retains audit history.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Archive'))]));if(ok!=true||!mounted)return;
  try{final audit=doc.reference.collection('audit').doc(),uid=FirebaseAuth.instance.currentUser!.uid;await db.runTransaction((tx)async{final fresh=await tx.get(doc.reference);tx.update(doc.reference,{'published':false,'active':false,'updatedAt':FieldValue.serverTimestamp(),'auditId':audit.id});tx.set(audit,{'action':'archive','actor':uid,'before':fresh.data()??{},'after':{'published':false,'active':false},'at':FieldValue.serverTimestamp()});});}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Archive failed')));}
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Transport management')),body:FutureBuilder<IdTokenResult?>(future:token,builder:(context,t){
  if(t.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
  if(t.data?.claims?['admin']!=true)return const Center(child:Text('Administrator permission required'));
  return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('transportDirectory').snapshots(),builder:(context,s){
   if(s.hasError)return const Center(child:Text('Deploy transport rules before use'));
   if(!s.hasData)return const Center(child:CircularProgressIndicator());
   final docs=s.data!.docs,filtered=docs.where((d){final r=d.data();return (!missing||r['recordType']=='route'&&r['fareMin']==null)&&['titleBn','titleEn','mode','operator','locationEn'].any((k)=>normalizeTransport(tv(r,k)).contains(normalizeTransport(search)));}).toList();
   return Column(children:[
    Padding(padding:const EdgeInsets.all(12),child:Wrap(spacing:8,children:[FilledButton.icon(onPressed:()=>edit(docs),icon:const Icon(Icons.add),label:const Text('New route / operator')),OutlinedButton(onPressed:importing?null:importSeed,child:Text(importing?'Importing…':'Import researched data')),OutlinedButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const TransportReportsPage())),child:const Text('Correction reports'))])),
    SwitchListTile(title:const Text('Routes with missing fares only'),value:missing,onChanged:(v)=>setState(()=>missing=v)),
    Padding(padding:const EdgeInsets.all(10),child:TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search transport records'),onChanged:(v)=>setState(()=>search=v))),
    Expanded(child:ListView.builder(itemCount:filtered.length,itemBuilder:(context,i){final d=filtered[i],r=d.data();return Card(child:ListTile(title:Text(tv(r,'titleBn')),subtitle:Text('${tv(r,'mode')} · ${r['recordType']=='route'?transportFare(r,true):tv(r,'verification')} · ${r['published']==true&&r['active']==true?'Public':'Draft / inactive'}'),onTap:()=>edit(docs,d),trailing:IconButton(tooltip:'Archive',onPressed:()=>archive(d),icon:const Icon(Icons.archive_outlined))));}))
   ]);
  });
 }));
}
class TransportReportsPage extends StatelessWidget{
 const TransportReportsPage({super.key});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Transport correction reports')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('transportReports').where('status',isEqualTo:'pending').limit(100).snapshots(),builder:(context,s){
  if(s.hasError)return const Center(child:Text('Admin access required'));if(!s.hasData)return const Center(child:CircularProgressIndicator());if(s.data!.docs.isEmpty)return const Center(child:Text('No pending reports'));
  return ListView(children:[for(final d in s.data!.docs)Card(child:ListTile(title:Text(tv(d.data(),'reason')),subtitle:Text(tv(d.data(),'recordId')),trailing:PopupMenuButton<String>(onSelected:(v)async{try{await d.reference.update({'status':v,'reviewedAt':FieldValue.serverTimestamp()});}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Review failed')));}},itemBuilder:(_)=>const [PopupMenuItem(value:'reviewed',child:Text('Mark reviewed')),PopupMenuItem(value:'dismissed',child:Text('Dismiss'))])))]);
 }));
}

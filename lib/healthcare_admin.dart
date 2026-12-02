import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'health_data.dart';
import 'health_appointments.dart';

class HealthcareAdminPage extends StatefulWidget{
 const HealthcareAdminPage({super.key});
 @override State<HealthcareAdminPage> createState()=>_HealthcareAdminPageState();
}
class _HealthcareAdminPageState extends State<HealthcareAdminPage>{
 late final Future<IdTokenResult?> token=FirebaseAuth.instance.currentUser?.getIdTokenResult(true)??Future.value(null);
 final db=FirebaseFirestore.instance;
 bool busy=false,needsReview=false;
 String query='';
 final fields=['titleBn','titleEn','descriptionBn','descriptionEn','locationBn','locationEn','village','union','phone','emergencyPhone','services','servicesBn','departments','tests','hours','specialty','workplace','qualification','chamber','schedule','fee','organizer','eventTime','registration','sourceUrl','extraSourceUrl','website','facebook','sourceType','checkedOn','registryId','secondaryRegistryId','mapPlaceId'];
 Future<void> edit(List<QueryDocumentSnapshot<Map<String,dynamic>>> existing,[DocumentSnapshot<Map<String,dynamic>>? doc])async{
  final original=doc?.data()??{},controls={for(final f in fields)f:TextEditingController(text:hv(original,f))};
  final lat=TextEditingController(text:hv(original,'latitude')),lon=TextEditingController(text:hv(original,'longitude'));
  var kind=healthKinds.containsKey(original['kind'])?original['kind'] as String:'clinic';
  var verification=healthStatuses.contains(original['verification'])?original['verification'] as String:'Pending';
  var published=original['published']==true,phoneVerified=original['phoneVerified']==true,emergencyVerified=original['emergencyPhoneVerified']==true,reviewed=false,ambulance=original['ambulanceListed']==true;
  final otherKinds=(original['alsoKinds'] is List?List<String>.from(original['alsoKinds'] as List):<String>[]).toSet();
  final form=GlobalKey<FormState>();
  final route=DialogRoute<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,local)=>AlertDialog(title:Text(doc==null?'New healthcare record':'Edit healthcare record'),content:SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
    DropdownButtonFormField<String>(initialValue:kind,isExpanded:true,items:healthKinds.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value[1]))).toList(),onChanged:(v)=>local(()=>kind=v!)),
    Wrap(spacing:4,children:[for(final k in healthKinds.keys.where((k)=>k!=kind))FilterChip(label:Text(healthKinds[k]![1]),selected:otherKinds.contains(k),onSelected:(v)=>local((){if(v)otherKinds.add(k);else otherKinds.remove(k);}))]),
    DropdownButtonFormField<String>(initialValue:verification,isExpanded:true,items:healthStatuses.map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>local(()=>verification=v!)),
    for(final k in fields)Padding(padding:const EdgeInsets.only(bottom:8),child:TextFormField(controller:controls[k],maxLines:k.startsWith('description')||k.startsWith('services')?3:1,decoration:InputDecoration(labelText:k),validator:(v){final x=(v??'').trim();if(['titleBn','titleEn','sourceUrl','checkedOn'].contains(k)&&x.isEmpty)return 'Required';if(k.endsWith('Url')||k=='website'||k=='facebook'){if(x.isNotEmpty&&healthSource(x)==null)return 'HTTPS source required';}if(k=='checkedOn'&&!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(x))return 'YYYY-MM-DD';if(x.length>1800)return 'Too long';return null;})),
    TextFormField(controller:lat,decoration:const InputDecoration(labelText:'Verified latitude (optional)'),keyboardType:TextInputType.numberWithOptions(decimal:true,signed:true),validator:(v)=>v==null||v.isEmpty||double.tryParse(v)!=null?null:'Invalid coordinate'),
    TextFormField(controller:lon,decoration:const InputDecoration(labelText:'Verified longitude (optional)'),keyboardType:TextInputType.numberWithOptions(decimal:true,signed:true),validator:(v)=>v==null||v.isEmpty||double.tryParse(v)!=null?null:'Invalid coordinate'),
    SwitchListTile(title:const Text('Publish'),value:published,onChanged:(v)=>local(()=>published=v)),
    CheckboxListTile(title:const Text('Institutional phone verified from source'),value:phoneVerified,onChanged:(v)=>local(()=>phoneVerified=v==true)),
    CheckboxListTile(title:const Text('Emergency number verified from source'),value:emergencyVerified,onChanged:(v)=>local(()=>emergencyVerified=v==true)),
    CheckboxListTile(title:const Text('Ambulance listed by official source (not live availability)'),value:ambulance,onChanged:(v)=>local(()=>ambulance=v==true)),
    const Text('Do not add private numbers, patient records or invented schedules. Verification covers the cited fields, not current service availability. Online appointment partnership can only be enabled by an authorized healthcare operator on the server.'),
    CheckboxListTile(title:const Text('I reviewed sources and verified every marked field'),value:reviewed,onChanged:(v)=>local(()=>reviewed=v==true)),
  ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:(){
   if(!form.currentState!.validate()||!reviewed||published&&verification=='Pending')return;
   final a=double.tryParse(lat.text),b=double.tryParse(lon.text);if((a==null)!=(b==null)||a!=null&&(b==null||a<22.55||a>23.05||b<91.2||b>91.85))return;
   final rid=controls['registryId']!.text.trim(),name=normalizedHealthName(controls['titleEn']!.text),address=controls['locationEn']!.text.trim().toLowerCase();
   if(existing.any((x)=>x.id!=doc?.id&&((rid.isNotEmpty&&hv(x.data(),'registryId')==rid)||(normalizedHealthName(hv(x.data(),'titleEn'))==name&&hv(x.data(),'locationEn').toLowerCase()==address)))){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Possible duplicate: edit the existing record.')));return;}
   final row=<String,dynamic>{'category':'Healthcare','kind':kind,'verification':verification,'published':published,'phoneVerified':phoneVerified,'emergencyPhoneVerified':emergencyVerified,'ambulanceListed':ambulance,'alsoKinds':otherKinds.where((k)=>k!=kind).toList(),'latitude':a,'longitude':b,'expiresAt':original['expiresAt'],'appointmentEnabled':original['appointmentEnabled']==true,'appointmentProviderId':original['appointmentProviderId']??'',for(final k in fields)k:controls[k]!.text.trim()};
   if(phoneVerified&&healthPhone(row)==null)return;
   if(emergencyVerified&&healthPhone({...row,'phone':row['emergencyPhone'],'phoneVerified':true})==null)return;
   Navigator.pop(ctx,row);
  },child:const Text('Save'))])));
  final result=await Navigator.of(context,rootNavigator:true).push(route);await route.completed;for(final c in [...controls.values,lat,lon])c.dispose();
  if(!mounted||result==null)return;
  try{
   final ref=doc?.reference??db.collection('healthDirectory').doc();
   final audit=ref.collection('audit').doc();
   final uid=FirebaseAuth.instance.currentUser!.uid;
   await db.runTransaction((tx)async{final current=await tx.get(ref);if(doc!=null&&current.data()?['updatedAt']!=original['updatedAt'])throw StateError('Changed; reload');
    tx.set(ref,{...result,'updatedAt':FieldValue.serverTimestamp(),'auditId':audit.id});
    tx.set(audit,{'action':doc==null?'create':'edit','actor':uid,'before':current.data()??{},'after':result,'at':FieldValue.serverTimestamp()});
   });
  }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Save failed; verify deployment and permissions.')));}
 }
 Future<void> archive(DocumentSnapshot<Map<String,dynamic>> doc)async{
  final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Archive incorrect record?'),content:const Text('Removes from public directory, retains audit history.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Archive'))]));if(ok!=true||!mounted)return;
  try{final a=doc.reference.collection('audit').doc(),uid=FirebaseAuth.instance.currentUser!.uid;await db.runTransaction((tx)async{final fresh=await tx.get(doc.reference);tx.update(doc.reference,{'published':false,'updatedAt':FieldValue.serverTimestamp(),'auditId':a.id});tx.set(a,{'action':'archive','actor':uid,'before':fresh.data()??{},'after':{'published':false},'at':FieldValue.serverTimestamp()});});}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Archive failed')));}
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Healthcare management')),body:FutureBuilder<IdTokenResult?>(future:token,builder:(context,t){
  if(t.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
  final claims=t.data?.claims??{};
  if(claims['admin']!=true)return const Center(child:Text('Administrator permission required'));
  return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('healthDirectory').snapshots(),builder:(context,s){
   if(s.hasError)return const Center(child:Text('Deploy healthcare rules before use'));
   if(!s.hasData)return const Center(child:CircularProgressIndicator());
   final docs=s.data!.docs,filtered=docs.where((d){final r=d.data();final date=DateTime.tryParse(hv(r,'checkedOn'));return (!needsReview||!confirmedHealth(r)||date==null||DateTime.now().difference(date).inDays>90)&&healthSearch(r,query,'','','','');}).toList();
   return Column(children:[Padding(padding:const EdgeInsets.all(12),child:Wrap(spacing:8,runSpacing:8,children:[FilledButton.icon(onPressed:()=>edit(docs),icon:const Icon(Icons.add),label:const Text('New healthcare record')),OutlinedButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const HealthReportsAdminPage())),child:const Text('Correction reports')),if(claims['healthFacility'] is String)OutlinedButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>HealthAppointmentsPage(english:true,providerId:claims['healthFacility'] as String))),child:const Text('Institution appointments'))])),
    SwitchListTile(title:const Text('Needs review / older than 90 days'),value:needsReview,onChanged:(v)=>setState(()=>needsReview=v)),
    Padding(padding:const EdgeInsets.all(10),child:TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search records'),onChanged:(v)=>setState(()=>query=v))),
    Expanded(child:ListView.builder(itemCount:filtered.length,itemBuilder:(context,i){final d=filtered[i],r=d.data();return Card(child:ListTile(title:Text(hv(r,'titleBn')),subtitle:Text('${hv(r,'verification')} · ${r['published']==true?'Public':'Draft'} · ${hv(r,'checkedOn')}'),onTap:()=>edit(docs,d),trailing:IconButton(tooltip:'Archive',onPressed:()=>archive(d),icon:const Icon(Icons.archive_outlined))));}))
   ]);
  });
 }));
}
class HealthReportsAdminPage extends StatelessWidget{
 const HealthReportsAdminPage({super.key});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Healthcare correction reports')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('healthReports').where('status',isEqualTo:'pending').limit(100).snapshots(),builder:(context,s){
  if(s.hasError)return const Center(child:Text('Admin access required'));
  if(!s.hasData)return const Center(child:CircularProgressIndicator());
  if(s.data!.docs.isEmpty)return const Center(child:Text('No pending correction reports'));
  return ListView(children:[for(final d in s.data!.docs)Card(child:ListTile(title:Text(hv(d.data(),'reason')),subtitle:Text(hv(d.data(),'facilityId')),trailing:PopupMenuButton<String>(onSelected:(v)async{try{await d.reference.update({'status':v,'reviewedAt':FieldValue.serverTimestamp()});}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Review failed')));}},itemBuilder:(_)=>const [PopupMenuItem(value:'reviewed',child:Text('Mark reviewed')),PopupMenuItem(value:'dismissed',child:Text('Dismiss'))])))]);
 }));
}

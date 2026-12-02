import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DonorImportPage extends StatefulWidget {
  const DonorImportPage({super.key});
  @override State<DonorImportPage> createState()=>_DonorImportPageState();
}
class _DonorImportPageState extends State<DonorImportPage>{
  final input=TextEditingController();
  List<Map<String,dynamic>> rows=[];
  final approved=<int,Map<String,dynamic>>{};
  bool busy=false;
  String message='';
  static const groups={'A+','A-','B+','B-','AB+','AB-','O+','O-'};
  static final phonePattern=RegExp(r'^01[0-9]{9}$');
  @override void dispose(){input.dispose();super.dispose();}
  void load(){
    try{
      final parsed=jsonDecode(input.text);
      if(parsed is! List||parsed.isEmpty||parsed.length>300)throw const FormatException();
      final next=parsed.map((r){
        final m=Map<String,dynamic>.from(r as Map);
        if(m['name'] is! String||!groups.contains(m['bloodGroup'])||m['candidatePhones'] is! List)throw const FormatException();
        return m;
      }).toList();
      setState((){rows=next;approved.clear();message='Review each donor individually. No records uploaded.';});
      input.clear();
    }catch(_){setState(()=>message='Invalid review JSON. Expected a list of donor records.');}
  }
  Future<void> review(int index) async{
    final row=rows[index];
    final name=TextEditingController(text:row['name'].toString()=='Unknown'?'':row['name'].toString());
    final location=TextEditingController(text:row['village']?.toString()??'');
    final candidates=(row['candidatePhones'] as List).map((p)=>p.toString()).where(phonePattern.hasMatch).toList();
    final phone=TextEditingController(text:candidates.length==1?candidates.first:'');
    bool adult=false,consent=false;
    final form=GlobalKey<FormState>();
    final route=DialogRoute<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,local)=>AlertDialog(
      title:Text('Review donor · ${row['bloodGroup']}'),
      content:SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Text('Authorized adult administrator: review explicit permission to publish this individual’s name, blood group, approved phone and general area. Do not enter a home address.'),
        TextFormField(controller:name,decoration:const InputDecoration(labelText:'Confirmed name'),validator:(v)=>v==null||v.trim().isEmpty||v.trim().toLowerCase()=='unknown'?'Confirmed name required':null),
        if(candidates.length>1)Wrap(children:candidates.map((p)=>TextButton(onPressed:()=>phone.text=p,child:Text(p))).toList()),
        TextFormField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Approved mobile number'),validator:(v)=>phonePattern.hasMatch(v?.trim()??'')?null:'11-digit Bangladesh mobile number required'),
        TextFormField(controller:location,decoration:const InputDecoration(labelText:'Village name (not home address)'),validator:(v)=>v==null||v.trim().isEmpty||v.trim().length>60?'Village required (max 60 characters)':null),
        CheckboxListTile(value:adult,onChanged:(v)=>local(()=>adult=v==true),title:const Text('Adult status confirmed')),
        CheckboxListTile(value:consent,onChanged:(v)=>local(()=>consent=v==true),title:const Text('Explicit public contact consent recorded'))
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:adult&&consent?(){if(form.currentState!.validate())Navigator.pop(ctx,{'titleBn':name.text.trim(),'titleEn':name.text.trim(),'phone':phone.text.trim(),'bloodGroup':row['bloodGroup'],'locationBn':location.text.trim(),'locationEn':location.text.trim()});}:null,child:const Text('Approve for draft'))]
    )));
    final result=await Navigator.of(context,rootNavigator:true).push(route);
    // A popped route still owns its text fields during the exit animation.
    await route.completed;
    name.dispose();location.dispose();phone.dispose();
    if(!mounted)return;
    if(mounted&&result!=null)setState(()=>approved[index]=result);
  }
  Future<void> save({bool publish=false}) async{
    if(busy||approved.isEmpty)return;
    if(publish){final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Publish reviewed adult donors?'),content:const Text('Only individually reviewed records with confirmed adult status and consent will be published. Never publish anyone without permission.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Publish reviewed records'))]));if(ok!=true||!mounted)return;}
    setState(()=>busy=true);
    try{
      final user=FirebaseAuth.instance.currentUser;
      if(user==null||(await user.getIdTokenResult(true)).claims?['admin']!=true)throw StateError('Admin required');
      final db=FirebaseFirestore.instance,collection=db.collection('listings');
      final existing=await collection.where('category',isEqualTo:'Blood donation').get();
      final phones=existing.docs.map((d)=>(d.data()['phone']??'').toString()).where((p)=>p.isNotEmpty).toSet();
      final batch=db.batch();
      int added=0,skipped=0;
      for(final row in approved.values){
        if(!phones.add(row['phone'].toString())){skipped++;continue;}
        batch.set(collection.doc(),{...row,'category':'Blood donation','descriptionBn':'সম্মত প্রাপ্তবয়স্ক রক্তদাতার প্রোফাইল। রক্তদানের যোগ্যতা স্বাস্থ্যসেবা প্রতিষ্ঠান নিশ্চিত করবে।','descriptionEn':'Consenting adult donor profile. A licensed blood service determines donation eligibility.','sourceUrl':'','sourceType':'Donor consent recorded by administrator','adultConfirmed':true,'donorConsent':true,'published':publish,'checkedOn':DateTime.now().toIso8601String().substring(0,10),'expiresAt':null,'updatedAt':FieldValue.serverTimestamp()});
        added++;
      }
      if(added>0)await batch.commit();
      if(mounted)setState((){message='$added records '+(publish?'published':'saved as drafts')+'; $skipped duplicate phone records skipped.';approved.clear();rows=[];});
    }catch(_){if(mounted)setState(()=>message='Import failed. Check administrator permissions, updated Firestore rules and connection.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Private donor import')),body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
    const Text('Paste private review JSON here. Unreviewed records stay in memory only; do not upload the file to a public repository.'),
    const SizedBox(height:12),TextField(controller:input,maxLines:4,decoration:const InputDecoration(labelText:'Review JSON',border:OutlineInputBorder())),
    OutlinedButton(onPressed:busy?null:load,child:const Text('Load for individual review')),
    Text(message),
    if(rows.isNotEmpty)...[
      Text('${rows.length} candidates · ${approved.length} approved for drafts'),
      for(var i=0;i<rows.length;i++)ListTile(title:Text(rows[i]['name'].toString()),subtitle:Text(rows[i]['bloodGroup'].toString()),trailing:Icon(approved.containsKey(i)?Icons.check_circle:Icons.chevron_right),onTap:busy?null:()=>review(i)),
      FilledButton(onPressed:busy||approved.isEmpty?null:()=>save(publish:true),child:const Text('Save & publish reviewed donors')),
      OutlinedButton(onPressed:busy||approved.isEmpty?null:()=>save(),child:const Text('Save approved drafts only'))
    ]
  ])));
}

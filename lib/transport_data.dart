import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const transportModes=<String,List<String>>{
 'local_bus':['লোকাল বাস','Local bus'],
 'interdistrict_bus':['আন্তঃজেলা বাস','Inter-district bus'],
 'cng':['সিএনজি','CNG'],
 'auto':['অটোরিকশা','Auto rickshaw'],
 'leguna':['লেগুনা','Leguna'],
 'easybike':['ইজিবাইক','Easy bike'],
 'motorcycle':['মোটরসাইকেল ভাড়া','Motorcycle rental'],
 'microbus':['মাইক্রোবাস','Microbus'],
 'car':['প্রাইভেট কার','Private car rental'],
 'truck':['ট্রাক / পিকআপ','Truck / pickup'],
 'school':['স্কুল ও কলেজ পরিবহন','School & college transport'],
 'other':['অন্যান্য','Other transport'],
};
const transportStatuses=['Verified','Cross-Checked','Unverified','Pending Confirmation'];
const transportFieldStatuses=['Unknown',...transportStatuses];
const transportReportReasons=['Incorrect fare','Incorrect route','Changed schedule','Service discontinued','Incorrect phone'];
String tv(Map<String,dynamic> r,String key)=>(r[key]??'').toString().trim();
String transportLabel(Map<String,dynamic> r,String base,bool en){
 final v=tv(r,base+(en?'En':'Bn'));return v.isNotEmpty?v:tv(r,base+'En');
}
String modeLabel(String mode,bool en)=>transportModes[mode]?[en?1:0]??mode;
String transportStatus(String s,bool en)=>en?s:const {'Verified':'যাচাইকৃত','Cross-Checked':'একাধিক উৎসে মেলে','Unverified':'যাচাই অসম্পূর্ণ','Pending Confirmation':'নিশ্চিতকরণ বাকি','Unknown':'তথ্য নেই'}[s]??s;
bool transportVisible(Map<String,dynamic> r)=>r['published']==true&&r['active']==true;
String transportFare(Map<String,dynamic> r,bool en){
 final a=r['fareMin'],b=r['fareMax'];
 if(a is! num||b is! num||!a.isFinite||!b.isFinite||a<=0||b<a)return en?'Fare unavailable':'ভাড়া জানা নেই';
 String n(num x)=>x==x.toInt()?x.toInt().toString():x.toString();
 return '৳'+n(a)+(a==b?'':'–'+n(b));
}
Uri? transportSource(String raw){final u=Uri.tryParse(raw);return u!=null&&u.scheme=='https'&&u.host.isNotEmpty&&u.userInfo.isEmpty?u:null;}
String? transportPhone(Map<String,dynamic> r){
 final phone=tv(r,'phone');return transportVisible(r)&&['Verified','Cross-Checked'].contains(r['phoneStatus'])&&transportSource(tv(r,'sourceUrl'))!=null&&transportSource(tv(r,'extraSourceUrl'))!=null&&tv(r,'sourceUrl')!=tv(r,'extraSourceUrl')&&RegExp(r'^(01[0-9]{9}|\+8801[0-9]{9}|0[0-9]{7,10})$').hasMatch(phone)?phone:null;
}
Uri? transportMap(Map<String,dynamic> r){
 if(r['recordType']=='route'){
  final a=tv(r,'fromEn'),b=tv(r,'toEn');
  if(a.isEmpty||b.isEmpty)return null;
  // Google Maps road directions, NOT confirmed public transport routing.
  return Uri.https('www.google.com','/maps/dir/',{'api':'1','origin':a+', Bangladesh','destination':b+', Bangladesh'});
 }
 final q=tv(r,'locationEn');if(q.isEmpty)return null;
 return Uri.https('www.google.com','/maps/search/',{'api':'1','query':tv(r,'titleEn')+', '+q+', Bangladesh'});
}
String normalizeTransport(String value)=>value.toLowerCase().replaceAll('mirsharai','mirsarai').replaceAll('মীরসরাই','মিরসরাই').replaceAll(RegExp(r'\s+'),' ').trim();
bool transportMatches(Map<String,dynamic> r,{String query='',String from='',String to='',String mode='',String type='route'}){
 if(!transportVisible(r)||r['recordType']!=type)return false;
 bool matches(String needle,List<String> keys)=>needle.isEmpty||keys.any((k)=>normalizeTransport(tv(r,k)).contains(normalizeTransport(needle)));
 return (mode.isEmpty||r['mode']==mode)&&matches(from,['fromBn','fromEn'])&&matches(to,['toBn','toEn'])&&matches(query,['titleBn','titleEn','operator','fromBn','fromEn','toBn','toEn','locationBn','locationEn','stops','notesBn','notesEn','mode']);
}
String transportKey(Map<String,dynamic> r)=>r['recordType']=='route'?[tv(r,'mode'),normalizeTransport(tv(r,'fromEn')),normalizeTransport(tv(r,'toEn')),normalizeTransport(tv(r,'operator'))].join('|'):[tv(r,'mode'),normalizeTransport(tv(r,'titleEn')),normalizeTransport(tv(r,'locationEn'))].join('|');
bool transportValid(Map<String,dynamic> r){
 final a=r['fareMin'],b=r['fareMax'];
 final fareOK=a==null&&b==null&&r['fareStatus']=='Unknown'||a is num&&b is num&&a.isFinite&&b.isFinite&&a>0&&b>=a&&b<=1000000&&r['fareStatus']!='Unknown'&&tv(r,'fareSource').isNotEmpty&&RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(tv(r,'fareDate'));
 final sourceOK=tv(r,'sourceType')=='User-provided'||transportSource(tv(r,'sourceUrl'))!=null;
 return ['route','operator'].contains(r['recordType'])&&transportModes.containsKey(r['mode'])&&transportStatuses.contains(r['verification'])&&transportFieldStatuses.contains(r['fareStatus'])&&transportFieldStatuses.contains(r['phoneStatus'])&&tv(r,'titleEn').isNotEmpty&&tv(r,'titleBn').isNotEmpty&&sourceOK&&fareOK&&(r['recordType']!='route'||['fromEn','fromBn','toEn','toBn'].every((k)=>tv(r,k).isNotEmpty))&&(!['Verified','Cross-Checked'].contains(r['fareStatus'])||transportSource(tv(r,'sourceUrl'))!=null&&transportSource(tv(r,'extraSourceUrl'))!=null&&tv(r,'sourceUrl')!=tv(r,'extraSourceUrl'))&&(!['Verified','Cross-Checked'].contains(r['phoneStatus'])||transportSource(tv(r,'sourceUrl'))!=null&&transportSource(tv(r,'extraSourceUrl'))!=null&&RegExp(r'^(01[0-9]{9}|\+8801[0-9]{9}|0[0-9]{7,10})$').hasMatch(tv(r,'phone')));
}
class TransportData{
 static Future<List<Map<String,dynamic>>>? _seed;
 static List<Map<String,dynamic>>? _loadedSeed;
 static Future<List<Map<String,dynamic>>> get seed=>_loadedSeed!=null?SynchronousFuture(_loadedSeed!):(_seed??=_load().then((rows){_loadedSeed=rows;return rows;}));
 static Future<List<Map<String,dynamic>>> _load()async{final raw=jsonDecode(await rootBundle.loadString('data/transport-seed.json')) as List;return raw.map((v)=>Map<String,dynamic>.from(v as Map)).toList();}
 static List<Map<String,dynamic>>? cache(SharedPreferences prefs){try{final v=jsonDecode(prefs.getString('transport-cache-v1')??'null');return v is List?v.map((r)=>Map<String,dynamic>.from(r as Map)).toList():null;}catch(_){return null;}}
 static Future<void> save(SharedPreferences prefs,List<Map<String,dynamic>> rows)async{
  final safe=rows.where(transportVisible).map((r)=>r.map((k,v)=>MapEntry(k,v is Timestamp?v.toDate().toUtc().toIso8601String():v))).toList();
  await prefs.setString('transport-cache-v1',jsonEncode(safe));await prefs.setString('transport-cache-date',DateTime.now().toUtc().toIso8601String());
 }
}

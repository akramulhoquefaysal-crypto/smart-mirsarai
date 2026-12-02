import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

const healthKinds=<String,List<String>>{
 'government':['সরকারি হাসপাতাল','Government hospitals'],
 'private':['বেসরকারি হাসপাতাল','Private hospitals'],
 'clinic':['ক্লিনিক','Clinics'],
 'community':['কমিউনিটি ক্লিনিক','Community clinics'],
 'union':['ইউনিয়ন স্বাস্থ্যকেন্দ্র','Union health centers'],
 'doctor':['চিকিৎসক তালিকা','Doctors'],
 'diagnostic':['ডায়াগনস্টিক সেন্টার','Diagnostic centers'],
 'ambulance':['অ্যাম্বুলেন্স সেবা','Ambulance services'],
 'pharmacy':['ফার্মেসি','Pharmacy directory'],
 'maternal':['মা ও শিশু স্বাস্থ্য','Maternal & child healthcare'],
 'notice':['স্বাস্থ্য নোটিশ ও ক্যাম্প','Health notices & camps'],
 'emergency':['জরুরি চিকিৎসা সেবা','Emergency medical services'],
};
const healthStatuses=['Verified','Cross-Checked','Unverified','Pending'];
const doctorSpecialties=['Medicine','Cardiology','Neurology','Orthopedics','Gynecology','Pediatrics','Dermatology','ENT','Surgery','Dental','Ophthalmology','Psychiatry','Other'];
const diagnosticTests=['CBC','Blood Sugar','Lipid Profile','Liver Function Test','Kidney Function Test','Thyroid','X-ray','Ultrasound','ECG','Other'];
const healthReportReasons=['Incorrect phone','Closed facility','Incorrect address','Outdated schedule','Incorrect services','Duplicate listing'];
String hv(Map<String,dynamic> r,String k)=>(r[k]??'').toString().trim();
bool confirmedHealth(Map<String,dynamic> r)=>['Verified','Cross-Checked'].contains(r['verification']);
bool healthVisible(Map<String,dynamic> r,{DateTime? now}){
 if(r['published']!=true||r['verification']=='Pending')return false;
 final raw=r['expiresAt'];if(raw==null)return true;
 final d=raw is Timestamp?raw.toDate():DateTime.tryParse(raw.toString());
 return d!=null&&d.isAfter(now??DateTime.now());
}
bool healthKind(Map<String,dynamic> r,String k)=>k.isEmpty||r['kind']==k||(r['alsoKinds'] is List&&(r['alsoKinds'] as List).contains(k))||(k=='ambulance'&&r['ambulanceListed']==true);
bool healthSearch(Map<String,dynamic> r,String q,String kind,String area,String specialty,String test){
 final values=['titleBn','titleEn','descriptionBn','descriptionEn','locationBn','locationEn','village','union','kind','specialty','workplace','services','servicesBn','tests','registryId'];
 bool match(String s,List<String> fields)=>s.trim().isEmpty||fields.any((k)=>hv(r,k).toLowerCase().contains(s.trim().toLowerCase()));
 return healthKind(r,kind)&&match(q,values)&&match(area,['locationBn','locationEn','village','union'])&&match(specialty,['specialty'])&&match(test,['tests','services','servicesBn']);
}
String? healthPhone(Map<String,dynamic> r){
 if(!confirmedHealth(r)||r['phoneVerified']!=true)return null;
 final phone=hv(r,'phone').replaceAll(RegExp(r'[\s-]'),'');
 return RegExp(r'^(?:999|16163|16263|01[0-9]{9}|\+8801[0-9]{9}|0[0-9]{7,10})$').hasMatch(phone)?phone:null;
}
Uri? healthSource(String raw){final u=Uri.tryParse(raw);return u!=null&&u.scheme=='https'&&u.host.isNotEmpty&&u.userInfo.isEmpty?u:null;}
Uri? healthMap(Map<String,dynamic> r){
 if(!confirmedHealth(r))return null;
 final lat=r['latitude'],lon=r['longitude'];
 final coords=lat is num&&lon is num&&lat.isFinite&&lon.isFinite&&lat>=22.55&&lat<=23.05&&lon>=91.2&&lon<=91.85;
 final place=hv(r,'mapPlaceId'),address=hv(r,'locationEn');
 if(coords)return Uri.https('www.google.com','/maps/dir/',{'api':'1','destination':'$lat,$lon'});
 // Only a source-backed address or explicit Maps place ID; no invented pin.
 if(place.isNotEmpty&&RegExp(r'^[A-Za-z0-9_-]{10,120}$').hasMatch(place)&&address.isNotEmpty)return Uri.https('www.google.com','/maps/dir/',{'api':'1','destination':hv(r,'titleEn')+', '+address,'destination_place_id':place});
 if(address.isEmpty||address=='Mirsharai, Chattogram, Bangladesh')return null;
 return Uri.https('www.google.com','/maps/search/',{'api':'1','query':hv(r,'titleEn')+', '+address});
}
String normalizedHealthName(String raw)=>raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0980-\u09ff]'),'').replaceAll('mirsharai','mirsarai');
List<Map<String,dynamic>> dedupHealth(Iterable<Map<String,dynamic>> rows){
 final seen=<String>{},ids=<String>{},out=<Map<String,dynamic>>[];
 for(final r in rows){
  final id=hv(r,'id'),registry=hv(r,'registryId'),name=normalizedHealthName(hv(r,'titleEn'));
  final key=registry.isNotEmpty?'registry:$registry':'name:$name:${hv(r,'locationEn').toLowerCase()}';
  if(id.isEmpty||!ids.add(id)||!seen.add(key))continue;
  final second=hv(r,'secondaryRegistryId');if(second.isNotEmpty)seen.add('registry:$second');
  out.add(r);
 }
 return out;
}
class HealthData {
 static Future<List<Map<String,dynamic>>>? _seed;
 static Future<List<Map<String,dynamic>>> get seed=>_seed??=_load();
 static Future<List<Map<String,dynamic>>> _load()async{final raw=jsonDecode(await rootBundle.loadString('data/healthcare-seed.json')) as List;return raw.map((v)=>Map<String,dynamic>.from(v as Map)).toList();}
 static Future<void> cache(SharedPreferences prefs,List<Map<String,dynamic>> rows)async{
  // Only PUBLIC rows are cached; never cache appointment or correction records.
  final clean=rows.where(healthVisible).map((r)=>r.map((k,v)=>MapEntry(k,v is Timestamp?v.toDate().toUtc().toIso8601String():v))).toList();
  await prefs.setString('health-public-cache',jsonEncode(clean));await prefs.setString('health-cache-date',DateTime.now().toUtc().toIso8601String());
 }
 static List<Map<String,dynamic>>? cached(SharedPreferences prefs){
  try{final x=jsonDecode(prefs.getString('health-public-cache')??'null');return x is List?x.map((v)=>Map<String,dynamic>.from(v as Map)).toList():null;}catch(_){return null;}
 }
}

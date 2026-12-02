import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const weatherCategories={'rain':['বৃষ্টির পূর্বাভাস','Rain forecast'],'heavy':['ভারী বৃষ্টির পূর্বাভাস','Heavy rain forecast'],'thunder':['বজ্রঝড়ের পূর্বাভাস','Thunderstorm forecast'],'lightning':['বজ্রপাতের ঝুঁকির পূর্বাভাস','Lightning risk forecast'],'wind':['দমকা বাতাসের পূর্বাভাস','Strong wind forecast'],'cyclone':['ঘূর্ণিঝড় (সরকারি)','Cyclone (official)'],'flood':['বন্যা (সরকারি)','Flood (official)'],'disaster':['অন্যান্য সরকারি সতর্কতা','Other official warnings'],'quake':['ভূমিকম্পের ঘটনা','Earthquake events'],'general':['সাধারণ আবহাওয়া','General weather']};
String weatherTopic(String category,String preset)=>category=='rain'?'weather_mirsarai_rain_$preset':'weather_mirsarai_$category';
bool anyWeatherEnabled(SharedPreferences prefs)=>weatherCategories.keys.any((k)=>prefs.getBool('wx_$k')==true);
bool anyNotificationsEnabled(SharedPreferences prefs)=>prefs.getBool('publicNotifications')==true||anyWeatherEnabled(prefs);
class WeatherPreferences extends StatefulWidget{
 final SharedPreferences prefs;
 final bool english;
 const WeatherPreferences({super.key,required this.prefs,required this.english});
 @override State<WeatherPreferences> createState()=>_WeatherPreferencesState();
}
class _WeatherPreferencesState extends State<WeatherPreferences>{
 bool busy=false;
 late String preset=widget.prefs.getString('wx_rain_preset')??'standard';
 String t(String bn,String en)=>widget.english?en:bn;
 Future<void> change(String category,bool next)async{
  if(busy||Firebase.apps.isEmpty)return;setState(()=>busy=true);
  final m=FirebaseMessaging.instance,topic=weatherTopic(category,preset);
  try{
   if(next){
    final p=await m.requestPermission();
    if(p.authorizationStatus!=AuthorizationStatus.authorized&&p.authorizationStatus!=AuthorizationStatus.provisional)throw StateError('Permission denied');
    await m.setAutoInitEnabled(true);await m.subscribeToTopic(topic);
   }else{await m.unsubscribeFromTopic(topic);}
   await widget.prefs.setBool('wx_$category',next);
   if(!anyNotificationsEnabled(widget.prefs)){await m.setAutoInitEnabled(false);await m.deleteToken();}
  }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('সেটিং পরিবর্তন করা যায়নি। ইন্টারনেট ও অনুমতি যাচাই করুন।','Unable to change setting. Check internet and permissions.'))));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> changePreset(String? next)async{
  if(next==null||next==preset||busy)return;setState(()=>busy=true);
  try{
   if(widget.prefs.getBool('wx_rain')==true){
    if(Firebase.apps.isEmpty)throw StateError('Firebase unavailable');
    final m=FirebaseMessaging.instance;
    await m.unsubscribeFromTopic(weatherTopic('rain',preset));
    try{await m.subscribeToTopic(weatherTopic('rain',next));}catch(_){await m.subscribeToTopic(weatherTopic('rain',preset));rethrow;}
   }
   await widget.prefs.setString('wx_rain_preset',next);if(mounted)setState(()=>preset=next);
  }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('বৃষ্টির সেটিং পরিবর্তন হয়নি।','Rain preference was not changed.'))));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('আবহাওয়া নোটিফিকেশন','Weather notifications'))),body:ListView(padding:const EdgeInsets.all(20),children:[
  Text(t('মীরসরাই এলাকার সতর্কতা','Mirsarai alert preferences'),style:Theme.of(context).textTheme.headlineMedium),
  const SizedBox(height:8),Text(t('নোটিফিকেশন ঐচ্ছিক। সার্ভার সক্রিয় থাকলে ও তথ্য পাওয়া গেলে পাঠানো হবে; জরুরি সরকারি সতর্কতার বিকল্প নয়।','Optional notifications require an active monitoring server and available data. They do not replace official emergency warnings.')),
  const SizedBox(height:16),
  for(final c in weatherCategories.entries)Card(child:SwitchListTile(title:Text(c.value[widget.english?1:0]),value:widget.prefs.getBool('wx_${c.key}')==true,onChanged:busy||Firebase.apps.isEmpty?null:(v)=>change(c.key,v))),
  const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:preset,isExpanded:true,decoration:InputDecoration(labelText:t('বৃষ্টির সতর্কতার সীমা','Rain alert threshold')),items:[
   DropdownMenuItem(value:'standard',child:Text(t('৫০% · ≥০.১ mm · ৬০ মিনিট','50% · ≥0.1 mm · 60 min'))),
   DropdownMenuItem(value:'early',child:Text(t('৫০% · ≥০.১ mm · ১২০ মিনিট','50% · ≥0.1 mm · 120 min'))),
   DropdownMenuItem(value:'high',child:Text(t('৭০% · ≥১ mm · ৬০ মিনিট','70% · ≥1 mm · 60 min'))),
  ],onChanged:busy?null:changePreset),
  const SizedBox(height:12),Text(t('সময়গুলো পূর্বাভাসের ঘণ্টাভিত্তিক সময়সীমা; বৃষ্টি শুরুর নির্ভুল সময় নয়।','These are hourly forecast windows, not exact rain start times.'))
 ]));
}

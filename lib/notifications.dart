import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'weather_preferences.dart';

class NotificationSetting extends StatefulWidget {
  final SharedPreferences prefs;
  final bool english;
  const NotificationSetting({super.key,required this.prefs,required this.english});
  @override State<NotificationSetting> createState()=>_NotificationSettingState();
}
class _NotificationSettingState extends State<NotificationSetting>{
  bool busy=false;
  late bool enabled=widget.prefs.getBool('publicNotifications')??false;
  String t(String bn,String en)=>widget.english?en:bn;
  Future<void> change(bool next) async{
    if(busy||Firebase.apps.isEmpty)return;
    setState(()=>busy=true);
    final messaging=FirebaseMessaging.instance;
    try{
      if(next){
        final permission=await messaging.requestPermission();
        if(permission.authorizationStatus!=AuthorizationStatus.authorized&&permission.authorizationStatus!=AuthorizationStatus.provisional)throw StateError('Permission denied');
        await messaging.setAutoInitEnabled(true);
        await messaging.subscribeToTopic('public_updates');
      }else{
        await messaging.unsubscribeFromTopic('public_updates');
        if(!anyWeatherEnabled(widget.prefs)){await messaging.setAutoInitEnabled(false);await messaging.deleteToken();}
      }
      await widget.prefs.setBool('publicNotifications',next);
      if(mounted)setState(()=>enabled=next);
    }catch(_){
      if(next){
        if(!anyWeatherEnabled(widget.prefs)){try{await messaging.setAutoInitEnabled(false);await messaging.deleteToken();}catch(_){}}
      }
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('নোটিফিকেশন সেটিংস পরিবর্তন হয়নি। সংযোগ ও ফোনের অনুমতি যাচাই করুন।','Notification setting was not changed. Check connection and device permissions.'))));
    }finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>SwitchListTile(title:Text(t('সেবার আপডেট','Service notifications')),subtitle:Text(t('ঐচ্ছিক সাধারণ তথ্য; জরুরি সতর্কতার বিকল্প নয়।','Optional public updates; not an emergency alert service.')),value:enabled,onChanged:busy||Firebase.apps.isEmpty?null:change);
}
StreamSubscription<RemoteMessage>? listenForPublicUpdates(SharedPreferences prefs,void Function(String) show){
  if(Firebase.apps.isEmpty)return null;
  return FirebaseMessaging.onMessage.listen((message){
    if(message.data['type']=='weather'){final category=message.data['category'];if(!weatherCategories.containsKey(category)||prefs.getBool('wx_$category')!=true)return;}else if(prefs.getBool('publicNotifications')!=true)return;
    final title=message.notification?.title??'';
    final body=message.notification?.body??'';
    final text=[title,body].where((v)=>v.isNotEmpty).join(' — ');
    if(text.isNotEmpty)show(text);
  });
}

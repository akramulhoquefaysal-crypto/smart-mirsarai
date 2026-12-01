import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'admin.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const apiKey=String.fromEnvironment('FIREBASE_WEB_API_KEY');
  const appId=String.fromEnvironment('FIREBASE_WEB_APP_ID');
  if(apiKey.isEmpty || appId.isEmpty){
    runApp(const MaterialApp(home:Scaffold(body:Center(child:Text('Web Firebase configuration required.')))));
    return;
  }
  try {
    await Firebase.initializeApp(options:const FirebaseOptions(apiKey:apiKey,appId:appId,messagingSenderId:'367750935783',projectId:'smart-mirsarai',authDomain:'smart-mirsarai.firebaseapp.com',storageBucket:'smart-mirsarai.firebasestorage.app'));
    runApp(MaterialApp(debugShowCheckedModeBanner:false,title:'Smart Mirsarai Admin',theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFF063D30)),scaffoldBackgroundColor:const Color(0xFFF7F7F2)),home:const AdminPage(categories:['Jobs','Economic zone','Healthcare','Emergency','Blood donation','Education','Agriculture','Contacts','Public services','Tourism'])));
  }catch(e){
    runApp(const MaterialApp(home:Scaffold(body:Center(child:Text('Firebase connection failed.')))));
  }
}

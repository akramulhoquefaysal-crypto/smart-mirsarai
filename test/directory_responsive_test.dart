import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/directory.dart';
import 'package:app/directory_page.dart';
import 'package:app/premium_theme.dart';
import 'package:app/government_services.dart';

void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 setUpAll(()async{await DirectoryData.seed;});
 for(final category in ['Jobs','Economic zone','Healthcare','Emergency','Blood donation','Education','Agriculture','Contacts','Public services','Tourism']){
  testWidgets('offline directory opens at phone width: $category',(tester)async{
   tester.view.physicalSize=const Size(360,800);
   tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);
   addTearDown(tester.view.resetDevicePixelRatio);
   SharedPreferences.setMockInitialValues({});
   final prefs=await SharedPreferences.getInstance();
   await tester.pumpWidget(MaterialApp(theme:premiumTheme(Brightness.light,false),builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:true),child:child!),home:DirectoryPage(category:category,title:category,description:'তথ্য ও সেবা',index:1,english:false,prefs:prefs)));
   await tester.pumpAndSettle();
   expect(find.byType(DirectoryPage),findsOneWidget);
   expect(tester.takeException(),isNull);
   await tester.pumpWidget(const SizedBox.shrink());
   await tester.pumpAndSettle();
  });
 }
 testWidgets('government service cards are readable with larger text and dark theme',(tester)async{
  tester.view.physicalSize=const Size(360,800);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(theme:premiumTheme(Brightness.dark,false),builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(1.3),disableAnimations:true),child:child!),home:const Scaffold(body:SingleChildScrollView(child:ExamServices(english:false)))));
  await tester.pumpAndSettle();
  expect(find.byType(OutlinedButton),findsNWidgets(6));
  expect(tester.takeException(),isNull);
 });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/transport_data.dart';
import 'package:app/transport_page.dart';
import 'package:app/premium_theme.dart';

void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 late List<Map<String,dynamic>> rows;
 setUpAll(()async{rows=await TransportData.seed;});
 test('all 18 user-reported fares preserve exact directional ranges',(){
  final expected=<String,List<int>>{
   'route-mirsarai-baraiyarhat-local_bus':[15,15],'route-mirsarai-baraiyarhat-cng':[40,40],
   'route-mirsarai-baratakia-local_bus':[10,10],'route-mirsarai-baratakia-cng':[10,10],
   'route-mirsarai-chattogram-local_bus':[100,150],'route-mirsarai-feni-interdistrict_bus':[80,80],
   'route-mirsarai-mithachara-local_bus':[10,10],'route-mirsarai-jorarganj-local_bus':[10,10],
   'route-mirsarai-thakurdighi-local_bus':[10,10],'route-mirsarai-abutorab-cng':[25,25],
   'route-baraiyarhat-karerhat-cng':[30,30],'route-baraiyarhat-feni-interdistrict_bus':[40,40],
   'route-baraiyarhat-chattogram-local_bus':[130,150],'route-baraiyarhat-mithachara-local_bus':[20,20],
   'route-baraiyarhat-jorarganj-local_bus':[10,10],'route-baratakia-chattogram-local_bus':[100,150],
   'route-baratakia-abutorab-cng':[15,15],'route-healthcomplex-durgapur-local_bus':[10,10],
  };
  expect(rows.length,30);expect(rows.map((r)=>r['id']).toSet().length,30);
  expect(rows.map(transportKey).toSet().length,30);
  expect(rows.every(transportValid),isTrue);
  final fares=rows.where((r)=>r['fareMin']!=null).toList();
  expect(fares.length,18);
  for(final r in fares){
   expect([r['fareMin'],r['fareMax']],expected[r['id']]);
   expect(r['fareStatus'],'Pending Confirmation');
   expect(r['fareSource'],contains('User-provided'));
  }
  expect(rows.where((r)=>r['recordType']=='route'&&r['fareMin']==null).length,5);
 });
 test('filters direction, mode, Bengali spelling and unknown values',(){
  final r=rows.firstWhere((r)=>r['id']=='route-mirsarai-baraiyarhat-local_bus');
  expect(transportMatches(r,from:'মীরসরাই',to:'বারইয়ারহাট',mode:'local_bus'),isTrue);
  expect(transportMatches(r,from:'Baraiyarhat',to:'Mirsarai'),isFalse);
  expect(transportMatches(r,mode:'cng'),isFalse);
  expect(transportMatches({...r,'active':false}),isFalse);
  expect(transportFare(r,true),'৳15');
  expect(transportFare({...r,'fareMin':null,'fareMax':null},false),'ভাড়া জানা নেই');
  expect(transportValid({...r,'fareMin':-1}),isFalse);
  expect(transportValid({...r,'fareStatus':'Verified','sourceUrl':'','extraSourceUrl':''}),isFalse);
 });
 test('only cross-checked business contacts and road map URLs',(){
  final contacts=rows.where((r)=>transportPhone(r)!=null).toList();
  expect(contacts.length,2);
  expect(contacts.every((r)=>r['recordType']=='operator'),isTrue);
  expect(transportPhone({...contacts.first,'phoneStatus':'Unverified'}),isNull);
  final r=rows.firstWhere((r)=>r['id']=='route-mirsarai-baraiyarhat-local_bus');
  final u=transportMap(r)!;
  expect(u.host,'www.google.com');expect(u.path,'/maps/dir/');expect(u.queryParameters['origin'],contains('Mirsarai'));
 });
 test('offline cache preserves only published active data',()async{
  SharedPreferences.setMockInitialValues({});final prefs=await SharedPreferences.getInstance();
  await TransportData.save(prefs,[...rows,{...rows.first,'id':'hidden','published':false}]);
  expect(TransportData.cache(prefs)?.length,30);
  expect(prefs.getString('transport-cache-date'),isNotNull);
 });
 testWidgets('transport dashboard renders and filters at mobile width',(tester)async{
  SharedPreferences.setMockInitialValues({});final prefs=await SharedPreferences.getInstance();
  tester.view.physicalSize=const Size(360,800);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(theme:premiumTheme(Brightness.light,false),home:TransportPage(english:false,prefs:prefs)));
  await tester.pumpAndSettle();
  expect(find.byType(TransportPage),findsOneWidget);
  final heading=find.text('রুট খুঁজুন');
  if(heading.evaluate().isEmpty){
   await tester.scrollUntilVisible(heading,200,scrollable:find.byType(Scrollable).first,maxScrolls:15);
   await tester.pumpAndSettle();
  }
  expect(heading,findsOneWidget);
  expect(find.text('যাত্রা শুরু'),findsOneWidget);
  expect(find.text('গন্তব্য'),findsOneWidget);
  expect(tester.takeException(),isNull);
  await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
 });
 testWidgets('fare details show source attribution and pending status',(tester)async{
  final r=rows.firstWhere((r)=>r['id']=='route-mirsarai-baraiyarhat-local_bus');
  await tester.pumpWidget(MaterialApp(theme:premiumTheme(Brightness.dark,true),home:TransportDetails(row:r,english:true)));
  await tester.pumpAndSettle();expect(find.text('৳15'),findsOneWidget);expect(find.text('Pending Confirmation'),findsWidgets);expect(tester.takeException(),isNull);
  await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
 });
}

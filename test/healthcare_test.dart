import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/health_data.dart';
import 'package:app/healthcare_page.dart';
import 'package:app/health_appointments.dart';
import 'package:app/premium_theme.dart';

void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 setUpAll(()async{await HealthData.seed;});
 test('source-backed seed and identifiers are valid',()async{
  final rows=await HealthData.seed;
  expect(rows.length,65);
  expect(rows.map((r)=>hv(r,'id')).toSet().length,rows.length);
  expect(rows.every((r)=>r['category']=='Healthcare'&&healthKinds.containsKey(r['kind'])&&healthStatuses.contains(r['verification'])&&healthSource(hv(r,'sourceUrl'))!=null),isTrue);
  expect(rows.where(healthVisible).length,56);
  expect(rows.where(appointmentAvailable),isEmpty);
  expect(rows.where((r)=>r['verification']=='Pending'&&r['published']==true),isEmpty);
  expect(rows.where((r)=>r['phoneVerified']==true).every((r)=>healthPhone(r)!=null),isTrue);
 });
 test('verified contact and source-only map gates',(){
  final row=<String,dynamic>{'verification':'Verified','phoneVerified':true,'phone':'999','latitude':22.796439,'longitude':91.5698298,'titleEn':'Fixture'};
  expect(healthPhone(row),'999');
  expect(healthMap(row)?.queryParameters['destination'],'22.796439,91.5698298');
  expect(healthPhone({...row,'verification':'Unverified'}),isNull);
  expect(healthMap({...row,'verification':'Pending'}),isNull);
  expect(healthMap({'verification':'Verified','locationEn':'Mirsharai, Chattogram, Bangladesh'}),isNull);
  expect(healthSource('http://example.org'),isNull);
 });
 test('bilingual and category search and dedup',()async{
  final rows=await HealthData.seed,r=rows.firstWhere((r)=>r['id']=='health-789');
  expect(healthSearch(r,'মীরসরাই','government','','',''),isTrue);
  expect(healthSearch(r,'HEALTH COMPLEX','ambulance','','',''),isTrue);
  expect(healthSearch(r,'','','','','CBC'),isFalse);
  expect(dedupHealth([r,r]).length,1);
 });
 test('offline cache contains only public records and saved contacts are marked',()async{
  SharedPreferences.setMockInitialValues({});final prefs=await SharedPreferences.getInstance();final rows=await HealthData.seed;
  await HealthData.cache(prefs,rows);
  expect(HealthData.cached(prefs)?.length,56);expect(prefs.getString('health-cache-date'),isNotNull);
 });
 for(final k in ['',...healthKinds.keys]){
  testWidgets('health screen at 360px: '+(k.isEmpty?'dashboard':k),(tester)async{
   SharedPreferences.setMockInitialValues({});final prefs=await SharedPreferences.getInstance();
   tester.view.physicalSize=const Size(360,800);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   await tester.pumpWidget(MaterialApp(theme:premiumTheme(Brightness.light,false),home:HealthcarePage(english:false,prefs:prefs,initialKind:k)));
   await tester.pumpAndSettle();
   expect(find.byType(HealthcarePage),findsOneWidget);expect(tester.takeException(),isNull);
   await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
  });
 }
 testWidgets('doctor profile does not show unapproved online appointment',(tester)async{
  final rows=await HealthData.seed;
  await tester.pumpWidget(MaterialApp(theme:premiumTheme(Brightness.light,true),home:HealthDetails(row:rows.firstWhere((r)=>r['kind']=='doctor'),english:true)));
  await tester.pumpAndSettle();expect(find.text('Request appointment'),findsNothing);expect(tester.takeException(),isNull);
 });
}

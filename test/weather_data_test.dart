import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/weather_data.dart';
import 'package:app/weather_page.dart';
import 'package:app/weather_preferences.dart';
import 'package:app/premium_theme.dart';

Map<String,dynamic> fixture(DateTime now){
 final ts=now.millisecondsSinceEpoch~/1000,base=ts-ts%3600;
 final times=List.generate(168,(i)=>base-3600+i*3600);
 final days=List.generate(7,(i)=>base+i*86400);
 return {'current':{'time':ts,'temperature_2m':26.2,'apparent_temperature':27.4,'relative_humidity_2m':60,'cloud_cover':40,'surface_pressure':1001,'wind_speed_10m':12,'wind_direction_10m':90,'weather_code':2,'is_day':1},'hourly':{'time':times,for(final k in forecastHourly.split(','))k:List.generate(times.length,(_)=>k=='temperature_2m'?26:k=='precipitation_probability'?45:0)},'daily':{'time':days,for(final k in forecastDaily.split(','))k:List.generate(days.length,(i)=>k=='sunrise'||k=='sunset'?days[i]+21600:25)}};
}
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('forecast contract rejects stale or malformed data',(){
  final now=DateTime.now().toUtc(),data=fixture(now);
  expect(validForecast(data,now),isTrue);
  expect(validForecast(data,now.add(const Duration(hours:4))),isFalse);
  final malformed=obj(data['hourly']);
   malformed['temperature_2m']=[null];
   data['hourly']=malformed;
  expect(validForecast(data,now),isFalse);
 });
 test('regional location, unit and time parameters',(){
  final uri=forecastUri(weatherPlaces.first);
  expect(uri.host,'api.open-meteo.com');expect(uri.queryParameters['forecast_days'],'7');expect(uri.queryParameters['timezone'],'Asia/Dhaka');
  expect(bdTime(DateTime.utc(2026,1,1,0,0)),'2026-01-01  06:00');
  expect(displayNum(null),'—');
 });
 test('quake distance and malformed records',(){
  final now=DateTime.now().millisecondsSinceEpoch;
  final data={'features':[{'id':'sample','geometry':{'coordinates':[91.575,22.7722,10]},'properties':{'time':now,'updated':now,'mag':4.2,'status':'reviewed','place':'Fixture only','url':'https://earthquake.usgs.gov/earthquakes/eventpage/sample'}},{'geometry':{'coordinates':[null]}}]};
  final result=parseQuakes(data);
  expect(result.length,1);expect(result.first.distance,closeTo(0,0.01));expect(result.first.magnitude,4.2);
 });
 test('notification preferences are independent',()async{
  SharedPreferences.setMockInitialValues({'wx_rain':true,'publicNotifications':false});final prefs=await SharedPreferences.getInstance();
  expect(anyNotificationsEnabled(prefs),isTrue);expect(weatherTopic('rain','high'),'weather_mirsarai_rain_high');
  await prefs.setBool('wx_rain',false);expect(anyNotificationsEnabled(prefs),isFalse);
 });
 testWidgets('dashboard uses fresh cached forecast without a network call',(tester)async{
  SharedPreferences.setMockInitialValues({});final prefs=await SharedPreferences.getInstance();
  final now=DateTime.now().toUtc();await WeatherRepository(prefs).save(weatherPlaces.first,fixture(now),now);
  tester.view.physicalSize=const Size(360,800);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(theme:premiumTheme(Brightness.light,true),builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:true),child:child!),home:WeatherPage(prefs:prefs,english:true)));
  await tester.pumpAndSettle();
  expect(find.text('26°C'),findsWidgets);
  expect(tester.takeException(),isNull);
  await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
 });
}

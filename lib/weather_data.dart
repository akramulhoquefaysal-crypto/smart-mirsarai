import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WeatherPlace {
 final String id,bn,en;
 final double lat,lon;
 const WeatherPlace(this.id,this.bn,this.en,this.lat,this.lon);
}
const weatherPlaces=[
 WeatherPlace('mirsarai','মীরসরাই, চট্টগ্রাম','Mirsarai, Chattogram',22.7722,91.5750),
 WeatherPlace('baraiyarhat','বারইয়ারহাট','Baraiyarhat',22.8945,91.5345),
 WeatherPlace('baratakiya','বড়তাকিয়া','Bara Takiya',22.7552,91.5862),
];
const forecastCurrent='temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,cloud_cover,surface_pressure,wind_speed_10m,wind_direction_10m,is_day';
const forecastHourly='temperature_2m,precipitation_probability,precipitation,weather_code,wind_speed_10m,wind_gusts_10m,uv_index';
const forecastDaily='temperature_2m_max,temperature_2m_min,weather_code,precipitation_probability_max,precipitation_sum,wind_speed_10m_max,wind_direction_10m_dominant,sunrise,sunset,uv_index_max';
Uri forecastUri(WeatherPlace p)=>Uri.https('api.open-meteo.com','/v1/forecast',{'latitude':p.lat.toString(),'longitude':p.lon.toString(),'current':forecastCurrent,'hourly':forecastHourly,'daily':forecastDaily,'forecast_days':'7','timezone':'Asia/Dhaka','timeformat':'unixtime','wind_speed_unit':'kmh','precipitation_unit':'mm'});
const quakeFeed='https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/2.5_week.geojson';
const bmdWarnings='https://www.bmd.gov.bd/web/en/warning';
const floodWarnings='https://ffwc.gov.bd/';
const disasterMap='https://aware.ddm.gov.bd/home/weather';
const forecastAttribution='https://open-meteo.com/';
Map<String,dynamic> obj(dynamic v)=>v is Map?Map<String,dynamic>.from(v):<String,dynamic>{};
num? number(dynamic v)=>v is num&&v.isFinite?v:null;
num? at(Map<String,dynamic> m,String key,int i){final l=m[key];return l is List&&i>=0&&i<l.length?number(l[i]):null;}
DateTime? epoch(dynamic value){final n=number(value);return n!=null&&n>0&&n<4102444800?DateTime.fromMillisecondsSinceEpoch(n.toInt()*1000,isUtc:true):null;}
String bdTime(DateTime t,{bool date=true}){final d=t.toUtc().add(const Duration(hours:6));String pad(int n)=>n.toString().padLeft(2,'0');return '${date?'${d.year}-${pad(d.month)}-${pad(d.day)}  ':''}${pad(d.hour)}:${pad(d.minute)}';}
String displayNum(dynamic value,{int digits=0,String unit=''}){final n=number(value);return n==null?'—':'${n.toStringAsFixed(digits)}$unit';}
bool validForecast(Map<String,dynamic> data,DateTime now){
 final c=obj(data['current']),h=obj(data['hourly']),d=obj(data['daily']);
 final t=epoch(c['time']),times=h['time'],days=d['time'];
 if(t==null||number(c['temperature_2m'])==null||t.difference(now).inMinutes.abs()>180||times is! List||days is! List||times.length<24||days.length<7)return false;
 for(final k in forecastHourly.split(',')){if(h[k] is! List||(h[k] as List).length!=times.length)return false;}
 for(final k in forecastDaily.split(',')){if(d[k] is! List||(d[k] as List).length!=days.length)return false;}
 if(!times.every((v)=>epoch(v)!=null)||!days.every((v)=>epoch(v)!=null))return false;
 for(var i=1;i<times.length;i++){if(epoch(times[i])!.difference(epoch(times[i-1])!)!=const Duration(hours:1))return false;}
 final next=times.where((v)=>epoch(v)!.isAfter(now)).length;
 return next>=24;
}
class WeatherSnapshot{
 final Map<String,dynamic> data;
 final DateTime fetched;
 final bool cached;
 const WeatherSnapshot(this.data,this.fetched,this.cached);
 bool get stale=>DateTime.now().toUtc().difference(fetched)>const Duration(hours:2)||!validForecast(data,DateTime.now().toUtc());
 Map<String,dynamic> get current=>obj(data['current']);
 Map<String,dynamic> get hourly=>obj(data['hourly']);
 Map<String,dynamic> get daily=>obj(data['daily']);
}
Future<Map<String,dynamic>> fetchWeatherJson(Uri url)async{
 final client=HttpClient()..connectionTimeout=const Duration(seconds:10);
 try{
  final request=await client.getUrl(url).timeout(const Duration(seconds:12));
  request.headers.set(HttpHeaders.acceptHeader,'application/json');request.headers.set(HttpHeaders.userAgentHeader,'SmartMirsarai/1.6');
  final response=await request.close().timeout(const Duration(seconds:15));
  if(response.statusCode!=200)throw HttpException('HTTP ${response.statusCode}');
  final bytes=await response.fold<List<int>>([], (a,b){if(a.length+b.length>5000000)throw StateError('Response too large');return a..addAll(b);}).timeout(const Duration(seconds:20));
  final data=jsonDecode(utf8.decode(bytes));if(data is! Map)throw FormatException('Invalid JSON');
  return obj(data);
 }finally{client.close(force:true);}
}
class WeatherRepository{
 final SharedPreferences prefs;
 WeatherRepository(this.prefs);
 String key(WeatherPlace p)=>'weather-v1-${p.id}';
 WeatherSnapshot? cached(WeatherPlace p){
  try{final v=obj(jsonDecode(prefs.getString(key(p))??'{}'));final fetched=epoch(v['fetched']);final data=obj(v['data']);if(fetched==null||data.isEmpty||DateTime.now().toUtc().difference(fetched)>const Duration(hours:24))return null;return WeatherSnapshot(data,fetched,true);}catch(_){return null;}
 }
 Future<WeatherSnapshot> load(WeatherPlace p,{bool refresh=false})async{
  final old=cached(p),now=DateTime.now().toUtc();
  if(!refresh&&old!=null&&!old.stale&&now.difference(old.fetched)<const Duration(minutes:15))return old;
  try{
   if(Firebase.apps.isNotEmpty&&p.id=='mirsarai'){
    try{
     final doc=await FirebaseFirestore.instance.collection('weatherPublic').doc('forecast').get(const GetOptions(source:Source.server)).timeout(const Duration(seconds:8));
     final v=doc.data(),fetched=epoch(v?['fetched']),data=obj(v?['data']);
     if(fetched!=null&&now.difference(fetched)<const Duration(minutes:30)&&!fetched.isAfter(now.add(const Duration(minutes:2)))&&validForecast(data,now)){
      await save(p,data,fetched);return WeatherSnapshot(data,fetched,false);
     }
    }catch(_){}
   }
   // Direct keyless fallback for the non-commercial community app.
   final data=await fetchWeatherJson(forecastUri(p));final fetched=DateTime.now().toUtc();
   if(!validForecast(data,fetched))throw FormatException('Forecast is incomplete or outdated');
   await save(p,data,fetched);return WeatherSnapshot(data,fetched,false);
  }catch(_){if(old!=null)return old;rethrow;}
 }
 Future<void> save(WeatherPlace p,Map<String,dynamic> data,DateTime fetched)=>prefs.setString(key(p),jsonEncode({'data':data,'fetched':fetched.millisecondsSinceEpoch~/1000})).then((_){});
}
double distanceKm(double lat,double lon,double lat2,double lon2){const r=math.pi/180;final a=math.pow(math.sin((lat2-lat)*r/2),2)+math.cos(lat*r)*math.cos(lat2*r)*math.pow(math.sin((lon2-lon)*r/2),2);return 6371*2*math.asin(math.sqrt(a.clamp(0,1)));}
class QuakeEvent{
 final String id,place,status,url;
 final double magnitude,depth,distance;
 final DateTime occurred,updated;
 const QuakeEvent(this.id,this.place,this.status,this.url,this.magnitude,this.depth,this.distance,this.occurred,this.updated);
}
List<QuakeEvent> parseQuakes(Map<String,dynamic> data,{double radius=500}){
 final result=<QuakeEvent>[],features=data['features'];if(features is! List)throw FormatException('Invalid USGS feed');
 for(final f in features){
  final v=obj(f),p=obj(v['properties']),g=obj(v['geometry']),coords=g['coordinates'];
  if(coords is! List||coords.length<3)continue;
  final lat=number(coords[1]),lon=number(coords[0]),depth=number(coords[2]),mag=number(p['mag']),time=number(p['time']),updated=number(p['updated']);
  if(lat==null||lon==null||depth==null||mag==null||time==null||updated==null||lat.abs()>90||lon.abs()>180||time<=0||time>4102444800000||updated<=0||updated>4102444800000)continue;
  final dist=distanceKm(weatherPlaces.first.lat,weatherPlaces.first.lon,lat.toDouble(),lon.toDouble());
  final url=Uri.tryParse(p['url']?.toString()??'');if(dist>radius||mag<2.5||url==null||url.scheme!='https'||url.host!='earthquake.usgs.gov')continue;
  result.add(QuakeEvent(v['id']?.toString()??'',p['place']?.toString()??'—',p['status']?.toString()??'unknown',url.toString(),mag.toDouble(),depth.toDouble(),dist,DateTime.fromMillisecondsSinceEpoch(time.toInt(),isUtc:true),DateTime.fromMillisecondsSinceEpoch(updated.toInt(),isUtc:true)));
 }
 result.sort((a,b)=>b.occurred.compareTo(a.occurred));return result;
}
String weatherCondition(int? code,bool en){
 if(code==null)return en?'Unavailable':'তথ্য নেই';
 if(code==0)return en?'Clear':'পরিষ্কার আকাশ';
 if(code<=2)return en?'Partly cloudy':'আংশিক মেঘলা';
 if(code==3)return en?'Overcast':'মেঘাচ্ছন্ন';
 if(code==45||code==48)return en?'Fog':'কুয়াশা';
 if(code>=95)return en?'Thunderstorm forecast':'বজ্রসহ বৃষ্টির পূর্বাভাস';
 if(code>=71&&code<=77||code==85||code==86)return en?'Snow forecast':'তুষারের পূর্বাভাস';
 if(code>=51&&code<=67||code>=80&&code<=82)return en?'Rain forecast':'বৃষ্টির পূর্বাভাস';
 return en?'Weather code $code':'আবহাওয়া কোড $code';
}

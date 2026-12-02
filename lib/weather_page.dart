import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:url_launcher/url_launcher.dart';
import 'premium_theme.dart';
import 'weather_data.dart';
import 'weather_preferences.dart';

IconData weatherIcon(int? code,{bool night=false}){
 if(code==null)return Icons.help_outline;
 if(code==0)return night?Icons.nightlight_round:Icons.wb_sunny_outlined;
 if(code<=2)return Icons.wb_cloudy_outlined;
 if(code==3||code==45||code==48)return Icons.cloud_outlined;
 if(code>=95)return Icons.thunderstorm_outlined;
 return Icons.water_drop_outlined;
}
Future<void> openWeatherSource(BuildContext context,String url)async{
 final u=Uri.tryParse(url);
 if(u==null||u.scheme!='https'||u.userInfo.isNotEmpty)return;
 try{if(await launchUrl(u,mode:LaunchMode.externalApplication))return;}catch(_){}
 if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('ওয়েবসাইট খোলা যায়নি / Unable to open source')));
}
class WeatherPage extends StatefulWidget{
 final SharedPreferences prefs;
 final bool english;
 const WeatherPage({super.key,required this.prefs,required this.english});
 @override State<WeatherPage> createState()=>_WeatherPageState();
}
class _WeatherPageState extends State<WeatherPage> with WidgetsBindingObserver{
 late WeatherPlace place=weatherPlaces.firstWhere((p)=>p.id==widget.prefs.getString('weather_place'),orElse:()=>weatherPlaces.first);
 late final repo=WeatherRepository(widget.prefs);
 WeatherSnapshot? snapshot;
 bool busy=false,failed=false,foreground=true;
 int request=0;
 Timer? timer;
 String t(String bn,String en)=>widget.english?en:bn;
 @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);snapshot=repo.cached(place);load();timer=Timer.periodic(const Duration(minutes:15),(_){if(foreground)load();});}
 @override void dispose(){timer?.cancel();WidgetsBinding.instance.removeObserver(this);super.dispose();}
 @override void didChangeAppLifecycleState(AppLifecycleState state){foreground=state==AppLifecycleState.resumed;if(foreground)load();}
 Future<void> load({bool refresh=false})async{
  if(busy&&!refresh)return;final token=++request,selected=place;
  setState((){busy=true;failed=false;});
  try{final data=await repo.load(selected,refresh:refresh);if(mounted&&token==request)setState(()=>snapshot=data);}
  catch(_){if(mounted&&token==request)setState(()=>failed=true);}
  finally{if(mounted&&token==request)setState(()=>busy=false);}
 }
 void select(String? id){if(id==null||id==place.id)return;setState((){place=weatherPlaces.firstWhere((p)=>p.id==id);snapshot=repo.cached(place);});widget.prefs.setString('weather_place',id);load(refresh:true);}
 void settings()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>WeatherPreferences(prefs:widget.prefs,english:widget.english)));
 Widget metric(IconData icon,String label,String value)=>Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:Theme.of(context).colorScheme.primary,size:22),const SizedBox(height:8),Text(label,style:Theme.of(context).textTheme.bodySmall),Text(value,style:Theme.of(context).textTheme.titleMedium)])));
 String val(Map<String,dynamic> v,String key,String unit,{int digits=0})=>displayNum(v[key],unit:unit,digits:digits);
 String av(Map<String,dynamic> v,String key,int i,String unit,{int digits=0})=>displayNum(at(v,key,i),unit:unit,digits:digits);
 String tm(num? n,{bool date=false})=>epoch(n)==null?'—':bdTime(epoch(n)!,date:date);
 Widget dashboard(WeatherSnapshot s){
  final c=s.current,h=s.hourly,d=s.daily,now=DateTime.now().toUtc();
  final times=h['time'] as List? ?? [],days=d['time'] as List? ?? [];
  final indices=List.generate(times.length,(i)=>i).where((i)=>epoch(times[i])?.isAfter(now)==true).take(24).toList();
  final code=number(c['weather_code'])?.toInt(),night=number(c['is_day'])==0;
  final currentIndex=times.lastIndexWhere((v)=>epoch(v)?.isBefore(now)==true);
  return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Container(width:double.infinity,padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:forest,borderRadius:BorderRadius.circular(20)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(t('বর্তমান আবহাওয়া · মডেলভিত্তিক','Current weather · model estimate'),style:const TextStyle(color:Colors.white70)),
    const SizedBox(height:16),Row(children:[Expanded(child:Text(val(c,'temperature_2m','°C'),style:const TextStyle(fontFamily:'Manrope',fontSize:46,fontWeight:FontWeight.w700,color:Colors.white))),Icon(weatherIcon(code,night:night),size:54,color:gold)]),
    Text(weatherCondition(code,widget.english),style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w600)),const SizedBox(height:8),
    Text(t('অনুভূত ','Feels like ')+val(c,'apparent_temperature','°C'),style:const TextStyle(color:Colors.white)),
   ])),
   const SizedBox(height:8),Text(t('উৎস: Open-Meteo · সংগ্রহ: ','Source: Open-Meteo · fetched: ')+bdTime(s.fetched)+' BST',style:Theme.of(context).textTheme.bodySmall),
   Text(s.stale?t('পুরোনো তথ্য — বর্তমান পরিস্থিতি নিশ্চিত নয়','Stale data — current conditions not confirmed'):s.cached?t('সংরক্ষিত সাম্প্রতিক তথ্য','Recent cached data'):t('সাম্প্রতিক তথ্য','Recently fetched'),style:Theme.of(context).textTheme.labelMedium),
   const SizedBox(height:16),
   LayoutBuilder(builder:(context,box){final width=(box.maxWidth-10)/2;return Wrap(spacing:10,children:[
    for(final item in [
     metric(Icons.water_drop_outlined,t('আর্দ্রতা','Humidity'),val(c,'relative_humidity_2m','%')),
     metric(Icons.air,t('বাতাস','Wind'),val(c,'wind_speed_10m',' km/h')+' · '+val(c,'wind_direction_10m','°')),
     metric(Icons.cloud_outlined,t('মেঘ','Cloud cover'),val(c,'cloud_cover','%')),
     metric(Icons.speed,t('বায়ুচাপ','Surface pressure'),val(c,'surface_pressure',' hPa')),
     metric(Icons.wb_sunny_outlined,'UV',av(h,'uv_index',currentIndex,'',digits:1)),
     metric(Icons.wb_twilight,t('সূর্যোদয় / সূর্যাস্ত','Sunrise / sunset'),tm(at(d,'sunrise',0))+' / '+tm(at(d,'sunset',0))),
    ])SizedBox(width:width,child:item)
   ]);}),
   const SizedBox(height:20),Text(t('পরবর্তী ২৪ ঘণ্টা','Next 24 hours'),style:Theme.of(context).textTheme.titleLarge),
   const SizedBox(height:8),Text(t('বৃষ্টির সম্ভাবনা ও পরিমাণ আগের এক ঘণ্টার সময়সীমার জন্য।','Rain probability and amount refer to the preceding hourly interval.')),
   const SizedBox(height:10),
   if(indices.isEmpty)Text(t('পূর্বাভাসের সময় শেষ','Forecast horizon expired')),
   SizedBox(height:MediaQuery.textScalerOf(context).scale(215),child:ListView.builder(scrollDirection:Axis.horizontal,itemCount:indices.length,itemBuilder:(context,j){final i=indices[j],prob=at(h,'precipitation_probability',i);return SizedBox(width:120,child:Card(margin:const EdgeInsets.only(right:10,bottom:4),child:Padding(padding:const EdgeInsets.all(12),child:Column(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
    Text(tm(number(times[i]))),Icon(weatherIcon(at(h,'weather_code',i)?.toInt()),color:Theme.of(context).colorScheme.primary,size:26),Text(av(h,'temperature_2m',i,'°C'),style:Theme.of(context).textTheme.titleMedium),
    Text(av(h,'precipitation_probability',i,'%')),if(prob!=null)LinearProgressIndicator(value:prob.toDouble().clamp(0,100)/100),Text(av(h,'precipitation',i,' mm',digits:1)),Text(av(h,'wind_speed_10m',i,' km/h'),style:Theme.of(context).textTheme.bodySmall)
   ]))));})),
   const SizedBox(height:20),Text(t('৭ দিনের পূর্বাভাস','7-day forecast'),style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:10),
   for(var i=0;i<days.length&&i<7;i++)Card(child:ExpansionTile(leading:Icon(weatherIcon(at(d,'weather_code',i)?.toInt()),color:Theme.of(context).colorScheme.primary),title:Text(tm(number(days[i]),date:true).split('  ').first),subtitle:Text(av(d,'temperature_2m_max',i,'°')+' / '+av(d,'temperature_2m_min',i,'°')+' · '+av(d,'precipitation_probability_max',i,'%')),children:[Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(weatherCondition(at(d,'weather_code',i)?.toInt(),widget.english)),Text(t('সম্ভাব্য বৃষ্টিপাত: ','Expected precipitation: ')+av(d,'precipitation_sum',i,' mm',digits:1)),Text(t('সর্বোচ্চ বাতাস: ','Maximum wind: ')+av(d,'wind_speed_10m_max',i,' km/h')+' · '+av(d,'wind_direction_10m_dominant',i,'°')),Text('UV max: '+av(d,'uv_index_max',i,'',digits:1)),Text(t('সূর্যোদয় / সূর্যাস্ত: ','Sunrise / sunset: ')+tm(at(d,'sunrise',i))+' / '+tm(at(d,'sunset',i)))
   ]))])),
   TextButton(onPressed:()=>openWeatherSource(context,forecastAttribution),child:const Text('Weather data: Open-Meteo (CC BY 4.0)')),
  ]);
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('আবহাওয়া','Weather')),actions:[IconButton(tooltip:t('সতর্কতা সেটিংস','Alert settings'),onPressed:settings,icon:const Icon(Icons.notifications_outlined))]),body:SafeArea(child:RefreshIndicator(onRefresh:()=>load(refresh:true),child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(20),children:[
  Text(t('আবহাওয়া ও সতর্কতা','Weather & alerts'),style:Theme.of(context).textTheme.headlineMedium),const SizedBox(height:12),
  DropdownButtonFormField<String>(initialValue:place.id,isExpanded:true,items:weatherPlaces.map((p)=>DropdownMenuItem(value:p.id,child:Text(widget.english?p.en:p.bn))).toList(),onChanged:select),
  const SizedBox(height:8),Text(t('এলাকার আনুমানিক পূর্বাভাস; GPS সংগ্রহ করা হয় না। সতর্কতা মীরসরাইয়ের জন্য।','Area-level forecast; no GPS collected. Alerts target Mirsarai.'),style:Theme.of(context).textTheme.bodySmall),
  const SizedBox(height:16),
  if(busy)const LinearProgressIndicator(),
  if(snapshot==null&&busy)const DirectorySkeleton(),
  if(snapshot==null&&!busy)Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(children:[Text(t('আবহাওয়ার তথ্য পাওয়া যায়নি।','Weather data unavailable.')),TextButton(onPressed:()=>load(refresh:true),child:Text(t('আবার চেষ্টা করুন','Retry')))]))),
  if(failed&&snapshot!=null)Text(t('আপডেট ব্যর্থ হয়েছে','Refresh failed')),
  if(snapshot!=null)Entrance(child:dashboard(snapshot!)),
  const SizedBox(height:16),FilledButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>DisasterPage(english:widget.english,prefs:widget.prefs))),icon:const Icon(Icons.warning_amber_outlined),label:Text(t('দুর্যোগ সতর্কতা ও ইতিহাস','Disaster alerts & history'))),
  OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>QuakePage(english:widget.english))),icon:const Icon(Icons.public),label:Text(t('ভূমিকম্পের তথ্য','Earthquake information'))),
  OutlinedButton.icon(onPressed:()=>openWeatherSource(context,disasterMap),icon:const Icon(Icons.map_outlined),label:Text(t('সরকারি দুর্যোগ মানচিত্র','Official disaster map'))),
  OutlinedButton.icon(onPressed:settings,icon:const Icon(Icons.notifications_outlined),label:Text(t('নোটিফিকেশন সেটিংস','Notification settings')))
 ]))));
}
class DisasterPage extends StatelessWidget{
 final bool english;
 final String? alertId;
 final SharedPreferences? prefs;
 const DisasterPage({super.key,required this.english,this.alertId,this.prefs});
 String t(String bn,String en)=>english?en:bn;
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('দুর্যোগ সতর্কতা','Disaster alerts'))),body:ListView(padding:const EdgeInsets.all(20),children:[
 Text(t('সরকারি সতর্কতা ও ইতিহাস','Official warnings & alert history'),style:Theme.of(context).textTheme.headlineMedium),
 const SizedBox(height:8),Text(t('সরাসরি সরকারি ওয়েবসাইট দেখুন। তালিকা খালি মানেই নিরাপদ নয়। স্বয়ংক্রিয় পূর্বাভাস সরকারি সতর্কতা নয়।','Consult official sources directly. An empty list does not mean safe conditions. Model advisories are not official warnings.')),
 for(final item in [(t('আবহাওয়া ও ঘূর্ণিঝড়','Weather & cyclone'),bmdWarnings),(t('বন্যা সতর্কতা','Flood warnings'),floodWarnings),(t('দুর্যোগ তথ্য ও মানচিত্র','Disaster information & maps'),disasterMap)])OutlinedButton.icon(onPressed:()=>openWeatherSource(context,item.$2),icon:const Icon(Icons.open_in_new),label:Text(item.$1)),
 const SizedBox(height:16),
 if(Firebase.apps.isEmpty)Text(t('সার্ভার সংযোগ নেই','Alert server unavailable'))else StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('weatherAlerts').orderBy('published',descending:true).limit(50).snapshots(includeMetadataChanges:true),builder:(context,s){
  if(s.hasError)return Text(t('সতর্কতা সার্ভার অনুপলব্ধ। সরকারি উৎস দেখুন।','Alert server unavailable. Consult official sources.'));
  if(!s.hasData)return const DirectorySkeleton();
  final rows=s.data!.docs.where((doc){final d=doc.data();final topic=d['rainPreset'];return topic==null||doc.id==alertId||topic==(prefs?.getString('wx_rain_preset')??'standard');}).toList();
  if(rows.isEmpty)return Text(t('কোনো সার্ভার রেকর্ড নেই।','No server records available.'));
  return Column(children:[
   if(s.data!.metadata.isFromCache)Text(t('সংরক্ষিত ইতিহাস · লাইভ নয়','Cached history · not live')),
   for(final doc in rows)Builder(builder:(context){final d=doc.data(),published=epoch(d['published']),expires=epoch(d['expires']);final expired=expires==null||expires.isBefore(DateTime.now().toUtc()),active=d['active']==true&&!expired;final severity=d['severity']?.toString()??'information';final color=severity=='critical'?Colors.red.shade800:severity=='severe'?Colors.deepOrange.shade800:severity=='advisory'?Colors.amber.shade800:Theme.of(context).colorScheme.primary;return Card(child:ExpansionTile(initiallyExpanded:doc.id==alertId,leading:Icon(Icons.warning_amber,color:color),title:Text((d[english?'titleEn':'titleBn']??'').toString()),subtitle:Text((active?t('সক্রিয়','Active'):t('ইতিহাস / মেয়াদ শেষ','History / expired'))+' · '+severity+' · '+(published==null?'—':bdTime(published))),children:[Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text((d[english?'bodyEn':'bodyBn']??'').toString()),Text(t('উৎস: ','Source: ')+(d['source']??'').toString()),if(d['classification']!=null)Text(t('সরকারি শ্রেণি: ','Source classification: ')+d['classification'].toString()),Text(t('এলাকা: ','Area: ')+(d['area']??'Mirsarai').toString()),Text(t('মেয়াদ: ','Valid until: ')+(expires==null?'—':bdTime(expires))),TextButton(onPressed:()=>openWeatherSource(context,(d['url']??'').toString()),child:Text(t('মূল উৎস','Original source')))]))]));})
  ]);
 })
 ]));
}
class QuakePage extends StatefulWidget{
 final bool english;
 const QuakePage({super.key,required this.english});
 @override State<QuakePage> createState()=>_QuakePageState();
}
class _QuakePageState extends State<QuakePage>{
 late Future<List<QuakeEvent>> future=load();
 DateTime? fetched;
 String t(String bn,String en)=>widget.english?en:bn;
 Future<List<QuakeEvent>> load()async{final data=await fetchWeatherJson(Uri.parse(quakeFeed));final result=parseQuakes(data);fetched=DateTime.now().toUtc();return result;}
 Future<void> refresh()async{setState(()=>future=load());try{await future;}catch(_){}}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('ভূমিকম্পের তথ্য','Earthquake information'))),body:RefreshIndicator(onRefresh:refresh,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(20),children:[
 Text(t('সাম্প্রতিক ভূমিকম্প','Recent earthquakes'),style:Theme.of(context).textTheme.headlineMedium),
 const SizedBox(height:8),Text(t('USGS-এর গত ৭ দিনের M2.5+ ঘটনা, মীরসরাই থেকে ৫০০ কিমি পর্যন্ত। তথ্য ঘটনার পরে আসে ও সংশোধিত হতে পারে; এটি আগাম ভবিষ্যদ্বাণী নয়। বাংলাদেশে আগাম শনাক্তকরণ কভারেজ নিশ্চিত নয়।','USGS M2.5+ events from the past week within 500 km of Mirsarai. Reports follow detection and may be revised; not a prediction. Early-warning coverage in Bangladesh is not verified.')),
 const SizedBox(height:12),Text(t('কম্পন হলে নিচু হন, মজবুত টেবিলের নিচে আশ্রয় নিন এবং ধরে থাকুন। স্থানীয় কর্তৃপক্ষের নির্দেশনা অনুসরণ করুন।','If shaking occurs: drop, cover and hold on. Follow local authorities.')),
 const SizedBox(height:12),FutureBuilder<List<QuakeEvent>>(future:future,builder:(context,s){
  if(s.connectionState!=ConnectionState.done)return const DirectorySkeleton();
  if(s.hasError)return Text(t('USGS তথ্য পাওয়া যায়নি। আবার চেষ্টা করুন।','USGS data unavailable. Pull to retry.'));
  final list=s.data??[];
  return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[if(fetched!=null)Text(t('সংগ্রহ: ','Fetched: ')+bdTime(fetched!)),if(list.isEmpty)Text(t('এই ফিডে নির্ধারিত সীমার মধ্যে কোনো ঘটনা নেই। এটি ঝুঁকিমুক্ত থাকার নিশ্চয়তা নয়।','No matching events in this feed; this is not an all-clear.')),
   for(final e in list)Card(child:ExpansionTile(leading:CircleAvatar(child:Text(e.magnitude.toStringAsFixed(1))),title:Text(e.place),subtitle:Text(bdTime(e.occurred)+' · '+e.distance.round().toString()+' km'),children:[Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t('গভীরতা: ','Depth: ')+e.depth.toStringAsFixed(1)+' km'),Text(t('USGS অবস্থা: ','USGS status: ')+e.status),Text(t('সংশোধন: ','Updated: ')+bdTime(e.updated)),TextButton(onPressed:()=>openWeatherSource(context,e.url),child:const Text('USGS event details'))]))]))
  ]);
 })
 ])));
}

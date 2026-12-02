import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'health_data.dart';

List<Map<String,dynamic>> healthMapPoints(Iterable<Map<String,dynamic>> records)=>records.where((r){
 final a=r['latitude'],b=r['longitude'];return healthVisible(r)&&confirmedHealth(r)&&a is num&&b is num&&a.isFinite&&b.isFinite&&a>=22.55&&a<=23.05&&b>=91.2&&b<=91.85;
}).toList();

class HealthcareMapPage extends StatelessWidget{
 final bool english;
 final List<Map<String,dynamic>> records;
 const HealthcareMapPage({super.key,required this.english,required this.records});
 String t(String bn,String en)=>english?en:bn;
 Future<void> open(BuildContext context,Uri uri)async{try{if(await launchUrl(uri,mode:LaunchMode.externalApplication))return;}catch(_){}if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Map link unavailable')));}
 @override Widget build(BuildContext context){
  final points=healthMapPoints(records);
  return Scaffold(appBar:AppBar(title:Text(t('স্বাস্থ্যসেবা মানচিত্র','Healthcare map'))),body:SafeArea(child:Column(children:[
   Padding(padding:const EdgeInsets.all(12),child:Text(t('শুধু যাচাইকৃত স্থানাঙ্কযুক্ত প্রতিষ্ঠান। মানচিত্রে না থাকলে তালিকা ও ঠিকানা দেখুন। GPS সংগ্রহ করা হয় না।','Only facilities with verified coordinates are pinned. Check the directory for other addresses. No GPS is collected.'))),
   if(points.isEmpty)Expanded(child:Center(child:Text(t('যাচাইকৃত স্থানাঙ্ক নেই','No verified coordinates'))))else Expanded(child:FlutterMap(options:MapOptions(initialCenter:LatLng((points.first['latitude'] as num).toDouble(),(points.first['longitude'] as num).toDouble()),initialZoom:12,minZoom:10,maxZoom:18),children:[
    TileLayer(urlTemplate:'https://tile.openstreetmap.org/{z}/{x}/{y}.png',userAgentPackageName:'com.smartmirsarai.app',maxNativeZoom:18,keepBuffer:1,panBuffer:0),
    MarkerLayer(markers:[for(final r in points)Marker(point:LatLng((r['latitude'] as num).toDouble(),(r['longitude'] as num).toDouble()),width:48,height:48,child:IconButton(tooltip:hv(r,english?'titleEn':'titleBn'),color:Theme.of(context).colorScheme.primary,iconSize:34,icon:const Icon(Icons.location_pin),onPressed:()=>showModalBottomSheet(context:context,builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text(hv(r,english?'titleEn':'titleBn'),style:Theme.of(context).textTheme.titleMedium),Text(hv(r,english?'locationEn':'locationBn')),if(healthMap(r)!=null)FilledButton.icon(onPressed:()=>open(ctx,healthMap(r)!),icon:const Icon(Icons.directions),label:Text(t('দিকনির্দেশনা','Directions')))
    ]))))))]),
   ])),
   Row(mainAxisAlignment:MainAxisAlignment.center,children:[Text('${points.length} '+t('টি স্থান','locations')),const SizedBox(width:8),TextButton(onPressed:()=>open(context,Uri.parse('https://www.openstreetmap.org/copyright')),child:const Text('© OpenStreetMap contributors'))]),
  ])));
 }
}

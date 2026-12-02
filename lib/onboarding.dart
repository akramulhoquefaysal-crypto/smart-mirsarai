import 'package:flutter/material.dart';
import 'brand_logo.dart';

class Welcome extends StatefulWidget {
  final bool english;
  final VoidCallback onLanguage,onDone;
  const Welcome({super.key,required this.english,required this.onLanguage,required this.onDone});
  @override State<Welcome> createState()=>_WelcomeState();
}
class _WelcomeState extends State<Welcome> {
  int page=0;
  String t(String bn,String en)=>widget.english?en:bn;
  @override Widget build(BuildContext context){
    final titles=[t('আপনার মীরসরাই।','Your Mirsarai.'),t('প্রয়োজনীয় সেবা।','Essential services.'),t('বিশ্বস্ত তথ্য।','Reliable information.')];
    final descriptions=[t('এক জায়গায় এলাকার তথ্য ও সেবা।','Local information and services in one place.'),t('চাকরি, শিক্ষা, স্বাস্থ্যসহ দশটি সেবা।','Ten service directories for your community.'),t('শুধু যাচাইকৃত প্রকাশিত তথ্য দেখুন।','Browse verified, published information.')];
    return Scaffold(backgroundColor:const Color(0xFF063D30),body:SafeArea(child:Padding(padding:const EdgeInsets.all(28),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Text('Smart Mirsarai.',style:TextStyle(fontFamily:'Manrope',color:Colors.white,fontSize:23,fontWeight:FontWeight.w700)),const Spacer(),TextButton(onPressed:widget.onLanguage,child:Text(t('EN','বাংলা'),style:const TextStyle(color:Colors.white)))]),
      const Spacer(),
      const BrandLogo(size:100),
      const SizedBox(height:24),
      Text('0${page+1} / 03',style:TextStyle(fontFamily:'Manrope',color:const Color(0xFFC4A36A),fontSize:15)),
      const SizedBox(height:24),
      Text(titles[page],style:(widget.english?const TextStyle(fontFamily:'Manrope'):const TextStyle(fontFamily:'HindSiliguri')).copyWith(fontSize:40,color:Colors.white,fontWeight:FontWeight.w600)),
      const SizedBox(height:18),Text(descriptions[page],style:const TextStyle(color:Color(0xFFD4E8DE),fontSize:18)),
      const Spacer(),
      SizedBox(width:double.infinity,child:FilledButton(style:FilledButton.styleFrom(backgroundColor:const Color(0xFFF7F7F2),foregroundColor:const Color(0xFF063D30),minimumSize:const Size(0,54)),onPressed:(){if(page==2)widget.onDone();else setState(()=>page++);},child:Text(page==2?t('শুরু করুন','Get started'):t('পরবর্তী','Continue')))),
      Center(child:TextButton(onPressed:widget.onDone,child:Text(t('এড়িয়ে যান','Skip'),style:const TextStyle(color:Colors.white))))
    ]))));
  }
}

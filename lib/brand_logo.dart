import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key,this.size=52});
  static final Future<Uint8List> bytes=rootBundle.loadString('assets/logo.webp.b64').then((s)=>base64Decode(s.trim()));
  @override Widget build(BuildContext context)=>SizedBox(width:size,height:size,child:ClipRRect(borderRadius:BorderRadius.circular(size*0.18),child:ColoredBox(color:const Color(0xFF065E47),child:FutureBuilder<Uint8List>(future:bytes,builder:(context,snapshot)=>snapshot.hasData?Image.memory(snapshot.data!,fit:BoxFit.contain,semanticLabel:'Smart Mirsarai logo'):const SizedBox.shrink()))));
}

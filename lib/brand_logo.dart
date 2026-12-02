import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class BrandLogo extends StatelessWidget {
 final double size;
 const BrandLogo({super.key,this.size=52});
 @override Widget build(BuildContext context)=>SizedBox.square(dimension:size,child:ClipRRect(borderRadius:BorderRadius.circular(size*0.18),child:SvgPicture.asset('assets/logo.svg',fit:BoxFit.contain,semanticsLabel:'Smart Mirsarai logo')));
}

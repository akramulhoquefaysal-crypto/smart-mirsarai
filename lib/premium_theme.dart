import 'package:flutter/material.dart';

const forest=Color(0xFF145C45), emerald=Color(0xFF25866B), ivory=Color(0xFFF8F8F2), charcoal=Color(0xFF202923), muted=Color(0xFF68736D), gold=Color(0xFFD6AE63);
ThemeData premiumTheme(Brightness brightness,bool english){
 final dark=brightness==Brightness.dark;
 final scheme=ColorScheme.fromSeed(seedColor:forest,brightness:brightness).copyWith(
  primary:dark?const Color(0xFF89D5B6):forest,secondary:dark?const Color(0xFF89D5B6):emerald,
  surface:dark?const Color(0xFF202923):Colors.white,onSurface:dark?ivory:charcoal,
  onSurfaceVariant:dark?const Color(0xFFB8C9C0):muted,outlineVariant:dark?const Color(0xFF42534A):const Color(0xFFE0E5DF),
  onPrimary:dark?charcoal:Colors.white);
 final base=ThemeData(useMaterial3:true,colorScheme:scheme);
 final family=english?'Manrope':'HindSiliguri';
 TextStyle style(double size,FontWeight weight,{double height=1.45})=>TextStyle(fontFamily:family,fontFamilyFallback:const ['HindSiliguri','Manrope'],fontSize:size,fontWeight:weight,height:height,color:scheme.onSurface,letterSpacing:0);
 final text=base.textTheme.copyWith(headlineLarge:style(32,FontWeight.w700,height:1.22),headlineMedium:style(30,FontWeight.w700,height:1.25),headlineSmall:style(24,FontWeight.w600),titleLarge:style(22,FontWeight.w600),titleMedium:style(18,FontWeight.w600),titleSmall:style(16,FontWeight.w600),bodyLarge:style(16,FontWeight.w400),bodyMedium:style(15,FontWeight.w400),bodySmall:style(13,FontWeight.w400).copyWith(color:scheme.onSurfaceVariant),labelLarge:style(14,FontWeight.w600),labelMedium:style(13,FontWeight.w500),labelSmall:style(12,FontWeight.w500));
 final bg=dark?const Color(0xFF141C18):ivory;
 return base.copyWith(scaffoldBackgroundColor:bg,textTheme:text,cardTheme:CardThemeData(color:scheme.surface,elevation:0,margin:const EdgeInsets.only(bottom:12),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16),side:BorderSide(color:scheme.outlineVariant))),appBarTheme:AppBarTheme(backgroundColor:bg,foregroundColor:scheme.onSurface,elevation:0,scrolledUnderElevation:0,titleTextStyle:text.titleMedium),inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:scheme.surface,contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:14),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14)),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide(color:scheme.outlineVariant))),filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(minimumSize:const Size(0,48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)))),navigationBarTheme:NavigationBarThemeData(backgroundColor:scheme.surface,elevation:0),chipTheme:base.chipTheme.copyWith(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))));
}
class Entrance extends StatelessWidget {
 final Widget child;
 const Entrance({super.key,required this.child});
 @override Widget build(BuildContext context)=>MediaQuery.disableAnimationsOf(context)?child:TweenAnimationBuilder<double>(tween:Tween(begin:0,end:1),duration:const Duration(milliseconds:240),curve:Curves.easeOut,builder:(context,v,c)=>Opacity(opacity:v,child:Transform.translate(offset:Offset(0,8*(1-v)),child:c)),child:child);
}
class DirectorySkeleton extends StatelessWidget {
 const DirectorySkeleton({super.key});
 @override Widget build(BuildContext context)=>Column(children:List.generate(3,(i)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Row(children:[Container(width:48,height:48,decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(12))),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(height:14,width:150,color:Theme.of(context).colorScheme.surfaceContainerHighest),const SizedBox(height:12),Container(height:10,width:200,color:Theme.of(context).colorScheme.surfaceContainerHighest)]))])))));
}

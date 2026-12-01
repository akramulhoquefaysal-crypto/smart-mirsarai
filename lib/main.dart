import 'package:flutter/material.dart';
import 'admin.dart';
import 'onboarding.dart';
import 'brand_logo.dart';
import 'directory.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const key = String.fromEnvironment('FIREBASE_API_KEY');
  if (key.isNotEmpty) {
    try {
      await Firebase.initializeApp(options: const FirebaseOptions(
        apiKey: key,
        appId: '1:367750935783:android:bbaa90e11bc3b3ffd6de42',
        messagingSenderId: '367750935783',
        projectId: 'smart-mirsarai',
        storageBucket: 'smart-mirsarai.firebasestorage.app',
      ));
    } catch (e) {
      debugPrint('Firebase initialization failed');
    }
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(SmartApp(prefs: prefs));
}
class Brand {
  static const name = 'Smart Mirsarai';
  static const green = Color(0xFF063D30);
  static const cream = Color(0xFFF7F7F2);
}
class Service {
  final String bn, en, description;
  final IconData icon;
  const Service(this.bn,this.en,this.description,this.icon);
}
const services = [
  Service('চাকরি ও নিয়োগ','Jobs','যাচাইকৃত চাকরির বিজ্ঞপ্তি ও আবেদন সংক্রান্ত তথ্য।',Icons.work_outline),
  Service('অর্থনৈতিক অঞ্চল','Economic zone','কোম্পানি ও শিল্পপ্রতিষ্ঠানের তথ্য।',Icons.factory_outlined),
  Service('হাসপাতাল ও ডাক্তার','Healthcare','হাসপাতাল ও চিকিৎসকের যাচাইকৃত তথ্য।',Icons.local_hospital_outlined),
  Service('জরুরি সেবা','Emergency','অ্যাম্বুলেন্স ও জরুরি সেবার যাচাইকৃত যোগাযোগ।',Icons.emergency),
  Service('রক্তদাতা','Blood donation','সম্মতিভিত্তিক ও নিরাপদ রক্তদান সেবার তথ্য।',Icons.bloodtype_outlined),
  Service('শিক্ষাপ্রতিষ্ঠান','Education','স্কুল, কলেজ ও অন্যান্য শিক্ষাপ্রতিষ্ঠানের তথ্য।',Icons.school_outlined),
  Service('কৃষিসেবা','Agriculture','কৃষি পরামর্শ ও সরকারি কৃষিসেবার তথ্য।',Icons.grass),
  Service('গুরুত্বপূর্ণ নম্বর','Contacts','প্রয়োজনীয় প্রতিষ্ঠানের যাচাইকৃত নম্বর।',Icons.phone_outlined),
  Service('সরকারি সেবা','Public services','সরকারি অফিস ও নাগরিক সেবার তথ্য।',Icons.account_balance_outlined),
  Service('পর্যটন','Tourism','দর্শনীয় স্থান ও নিরাপত্তা সংক্রান্ত তথ্য।',Icons.landscape_outlined),
];
class SmartApp extends StatefulWidget {
  final SharedPreferences prefs;
  const SmartApp({super.key,required this.prefs});
  @override State<SmartApp> createState()=>_SmartAppState();
}
class _SmartAppState extends State<SmartApp> {
  late bool welcomed = widget.prefs.getBool('welcomed') ?? false;
  late bool dark = widget.prefs.getBool('dark') ?? false;
  late bool english = widget.prefs.getBool('english') ?? false;
  ThemeData theme(Brightness b) {
    final base=ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:Brand.green,brightness:b));
    final fonts=english?GoogleFonts.manropeTextTheme(base.textTheme):GoogleFonts.notoSansBengaliTextTheme(base.textTheme);
    return base.copyWith(scaffoldBackgroundColor:b==Brightness.light?Brand.cream:const Color(0xFF141C18),textTheme:fonts,appBarTheme:AppBarTheme(backgroundColor:b==Brightness.light?Brand.cream:const Color(0xFF141C18),elevation:0,scrolledUnderElevation:0),navigationBarTheme:NavigationBarThemeData(elevation:0,backgroundColor:b==Brightness.light?Brand.cream:const Color(0xFF141C18)));
  }
  @override Widget build(BuildContext context)=>MaterialApp(
    title:Brand.name,debugShowCheckedModeBanner:false,
    localizationsDelegates:GlobalMaterialLocalizations.delegates,
    supportedLocales:const [Locale('en'),Locale('bn')],
    locale:Locale(english?'en':'bn'),
    theme:theme(Brightness.light),darkTheme:theme(Brightness.dark),themeMode:dark?ThemeMode.dark:ThemeMode.light,
    home:!welcomed?Welcome(english:english,onLanguage:(){setState(()=>english=!english);widget.prefs.setBool('english',english);},onDone:(){setState(()=>welcomed=true);widget.prefs.setBool('welcomed',true);}):Home(prefs:widget.prefs,english:english,dark:dark,onLanguage:(){setState(()=>english=!english);widget.prefs.setBool('english',english);},onTheme:(){setState(()=>dark=!dark);widget.prefs.setBool('dark',dark);}),
  );
}
class Home extends StatefulWidget {
  final SharedPreferences prefs;
  final bool english,dark;
  final VoidCallback onLanguage,onTheme;
  const Home({super.key,required this.prefs,required this.english,required this.dark,required this.onLanguage,required this.onTheme});
  @override State<Home> createState()=>_HomeState();
}
class _HomeState extends State<Home> {
  int tab=0;
  String query='';
  late Set<String> saved=(widget.prefs.getStringList('saved')??[]).toSet();
  String t(String bn,String en)=>widget.english?en:bn;
  void toggle(Service s){setState((){if(!saved.add(s.en))saved.remove(s.en);});widget.prefs.setStringList('saved',saved.toList());}
  void open(Service s){Navigator.push(context,MaterialPageRoute(builder:(context)=>Scaffold(
    appBar:AppBar(title:Text(t(s.bn,s.en))),
    body:ListView(padding:const EdgeInsets.all(24),children:[
      Text('${(services.indexOf(s)+1).toString().padLeft(2,'0')} / DIRECTORY',style:GoogleFonts.manrope(fontSize:12,fontWeight:FontWeight.w700,color:Theme.of(context).colorScheme.primary)),
      const SizedBox(height:24),
      Text(t(s.bn,s.en),style:(widget.english?GoogleFonts.manrope():GoogleFonts.anekBangla()).copyWith(fontSize:32,fontWeight:FontWeight.w600)),
      const SizedBox(height:12),
      Text(t(s.description,'Verified local information for '+s.en+'.')),
      const SizedBox(height:24),
      FutureBuilder<List<Map<String,dynamic>>>(
        future:DirectoryData.seed,
        builder:(context,seedSnapshot){
          if(!seedSnapshot.hasData && !seedSnapshot.hasError)return const Center(child:CircularProgressIndicator());
          final local=DirectoryData.local(seedSnapshot.data??[],s.en);
          Widget render(List<Map<String,dynamic>> rows,bool offline){
            return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              if(offline)Padding(padding:const EdgeInsets.only(bottom:16),child:Text(t('সংরক্ষিত তথ্য • সর্বশেষ অবস্থা উৎস থেকে যাচাই করুন।','Offline directory • confirm current status with the source.'),style:Theme.of(context).textTheme.bodySmall)),
              if(rows.isEmpty)Text(t('এখনো প্রকাশিত তথ্য নেই।','No published listings yet.')),
              ...rows.map((data)=>Column(children:[
                const Divider(height:1),
                ListTile(contentPadding:EdgeInsets.zero,
                  title:Text((data[widget.english?'titleEn':'titleBn']??'').toString()),
                  subtitle:Text((data[widget.english?'descriptionEn':'descriptionBn']??'').toString(),maxLines:2,overflow:TextOverflow.ellipsis),
                  trailing:const Icon(Icons.chevron_right),
                  onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>Scaffold(
                    appBar:AppBar(title:Text(t(s.bn,s.en))),
                    body:ListView(padding:const EdgeInsets.all(24),children:[
                      Text((data[widget.english?'titleEn':'titleBn']??'').toString(),style:Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height:16),
                      SelectableText((data[widget.english?'descriptionEn':'descriptionBn']??'').toString()),
                      const SizedBox(height:24),
                      if(data['checkedOn']!=null)Text(t('তথ্য যাচাইয়ের তারিখ: ','Source review date: ')+data['checkedOn'].toString()),
                      if((data['sourceUrl']??'').toString().isNotEmpty)...[Text(t('তথ্যসূত্র','Source')),SelectableText(data['sourceUrl'].toString())]
                    ]),
                  ))),
                )
              ]))
            ]);
          }
          if(Firebase.apps.isEmpty)return render(local,true);
          return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
            stream:FirebaseFirestore.instance.collection('listings').where('category',isEqualTo:s.en).where('published',isEqualTo:true).snapshots(),
            builder:(context,snapshot){
              if(snapshot.hasError || !snapshot.hasData)return render(local,true);
              final docs=snapshot.data!.docs;
              if(docs.isEmpty && snapshot.data!.metadata.isFromCache)return render(local,true);
              final rows=docs.map((d)=>d.data()).where(DirectoryData.visible).toList();
              return render(rows,snapshot.data!.metadata.isFromCache);
            },
          );
        },
      )
    ])
  )));}
  @override Widget build(BuildContext context){
    final cs=Theme.of(context).colorScheme;
    final visible=services.where((s)=>(tab!=1||saved.contains(s.en))&&(s.bn.contains(query)||s.en.toLowerCase().contains(query.toLowerCase()))).toList();
    return Scaffold(
      appBar:AppBar(title:Row(children:[const BrandLogo(size:38),const SizedBox(width:10),Flexible(child:Text(Brand.name,overflow:TextOverflow.ellipsis,style:GoogleFonts.manrope(fontWeight:FontWeight.w700,fontSize:20,letterSpacing:-1)))]),actions:[IconButton(tooltip:t('ভাষা','Language'),onPressed:widget.onLanguage,icon:const Icon(Icons.translate)),IconButton(tooltip:t('থিম','Theme'),onPressed:widget.onTheme,icon:Icon(widget.dark?Icons.light_mode_outlined:Icons.dark_mode_outlined))]),
      body:SafeArea(child:tab==2?ListView(padding:const EdgeInsets.all(20),children:[
        Text(t('সেটিংস','Settings'),style:Theme.of(context).textTheme.headlineMedium),
        SwitchListTile(title:Text(t('ইংরেজি ভাষা','English')),value:widget.english,onChanged:(_)=>widget.onLanguage()),
        SwitchListTile(title:Text(t('ডার্ক মোড','Dark mode')),value:widget.dark,onChanged:(_)=>widget.onTheme()),
        const ListTile(title:Text('Smart Mirsarai'),subtitle:Text('1.0.0 • Preview')),
        if(Firebase.apps.isNotEmpty) ListTile(leading:const Icon(Icons.admin_panel_settings_outlined),title:Text(t('অ্যাডমিন প্যানেল','Admin dashboard')),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AdminPage(categories:services.map((s)=>s.en).toList()))))
      ]):CustomScrollView(slivers:[
        SliverPadding(padding:const EdgeInsets.all(20),sliver:SliverList.list(children:[
          if(tab==0)...[
            Row(children:[Icon(Icons.location_on_outlined,color:cs.primary),const SizedBox(width:8),Text(t('মীরসরাই, চট্টগ্রাম','Mirsarai, Chattogram'))]),
            const SizedBox(height:18),
            Container(padding:const EdgeInsets.all(26),decoration:BoxDecoration(color:Brand.green,borderRadius:BorderRadius.circular(8)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('MIRSARAI  /  CHATTOGRAM',style:GoogleFonts.manrope(color:const Color(0xFFC4A36A),fontSize:11,fontWeight:FontWeight.w700,letterSpacing:1.4)),
              const SizedBox(height:20),
              Text(t('আপনার মীরসরাই।\nআপনার হাতের মুঠোয়।','Your Mirsarai.\nAt your fingertips.'),style:(widget.english?GoogleFonts.manrope():GoogleFonts.anekBangla()).copyWith(color:Colors.white,fontSize:32,fontWeight:FontWeight.w600)),
              const SizedBox(height:8),Text(t('প্রয়োজনীয় তথ্য ও সেবা, এক জায়গায়।','Essential services and information in one place.'),style:const TextStyle(color:Color(0xFFD4E8DE)))
            ])),
            const SizedBox(height:20),
          ],
          TextField(key:ValueKey(tab),onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(hintText:t('সেবা খুঁজুন','Search services'),prefixIcon:const Icon(Icons.search),filled:false,border:OutlineInputBorder(borderRadius:BorderRadius.circular(8),borderSide:BorderSide(color:cs.outlineVariant)))),
          const SizedBox(height:22),
          Text(tab==1?t('সংরক্ষিত সেবা','Saved services'):t('সকল সেবা','All services'),style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700)),
          if(visible.isEmpty)Padding(padding:const EdgeInsets.all(20),child:Text(t('কোনো সেবা পাওয়া যায়নি','No services found')))
        ])),
        SliverPadding(padding:const EdgeInsets.fromLTRB(24,0,24,24),sliver:SliverList(delegate:SliverChildBuilderDelegate((context,i){
          final service=visible[i];
          return Column(children:[
            const Divider(height:1),
            InkWell(onTap:()=>open(service),child:Padding(padding:const EdgeInsets.symmetric(vertical:14),child:Row(children:[
              SizedBox(width:30,child:Text((services.indexOf(service)+1).toString().padLeft(2,'0'),style:GoogleFonts.manrope(fontSize:12,fontWeight:FontWeight.w700,color:cs.primary))),
              Icon(service.icon,size:24,color:cs.primary),
              const SizedBox(width:14),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(t(service.bn,service.en),style:(widget.english?GoogleFonts.manrope():GoogleFonts.anekBangla()).copyWith(fontSize:20,fontWeight:FontWeight.w600)),
                Text(t(service.en,service.bn),style:Theme.of(context).textTheme.bodySmall?.copyWith(color:cs.onSurfaceVariant))
              ])),
              IconButton(tooltip:t('সংরক্ষণ','Save'),onPressed:()=>toggle(service),icon:Icon(saved.contains(service.en)?Icons.bookmark:Icons.bookmark_border,size:20)),
              Icon(Icons.chevron_right,size:20,color:cs.primary)
            ]))),
          ]);
        },childCount:visible.length)))

      ])),
      bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState((){tab=i;query='';}),destinations:[
        NavigationDestination(icon:const Icon(Icons.home_outlined),selectedIcon:const Icon(Icons.home),label:t('হোম','Home')),
        NavigationDestination(icon:const Icon(Icons.bookmark_outline),label:t('সংরক্ষিত','Saved')),
        NavigationDestination(icon:const Icon(Icons.settings_outlined),label:t('সেটিংস','Settings'))
      ]),
    );
  }
}

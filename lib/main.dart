import 'package:flutter/material.dart';
import 'admin.dart';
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
  static const green = Color(0xFF065F46);
  static const cream = Color(0xFFF7F8F4);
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
  late bool dark = widget.prefs.getBool('dark') ?? false;
  late bool english = widget.prefs.getBool('english') ?? false;
  ThemeData theme(Brightness b) {
    final base=ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:Brand.green,brightness:b));
    return base.copyWith(scaffoldBackgroundColor:b==Brightness.light?Brand.cream:null,textTheme:english?GoogleFonts.manropeTextTheme(base.textTheme):GoogleFonts.notoSansBengaliTextTheme(base.textTheme));
  }
  @override Widget build(BuildContext context)=>MaterialApp(
    title:Brand.name,debugShowCheckedModeBanner:false,
    localizationsDelegates:GlobalMaterialLocalizations.delegates,
    supportedLocales:const [Locale('en'),Locale('bn')],
    locale:Locale(english?'en':'bn'),
    theme:theme(Brightness.light),darkTheme:theme(Brightness.dark),themeMode:dark?ThemeMode.dark:ThemeMode.light,
    home:Home(prefs:widget.prefs,english:english,dark:dark,onLanguage:(){setState(()=>english=!english);widget.prefs.setBool('english',english);},onTheme:(){setState(()=>dark=!dark);widget.prefs.setBool('dark',dark);}),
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
      Icon(s.icon,size:56,color:Theme.of(context).colorScheme.primary),
      const SizedBox(height:24),
      Text(t(s.bn,s.en),style:Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height:12),
      Text(t(s.description,'Verified local information for '+s.en+'.')),
      const SizedBox(height:24),
      if (Firebase.apps.isEmpty)
        Text(t('অনলাইন সংযোগ এখনো চালু হয়নি।','Online connection is not configured.'))
      else
        StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
          stream: FirebaseFirestore.instance.collection('listings').where('category',isEqualTo:s.en).where('published',isEqualTo:true).snapshots(),
          builder:(context,snapshot){
            if(snapshot.hasError) return Text(t('তথ্য লোড করা যায়নি।','Could not load listings.'));
            if(!snapshot.hasData) return const Center(child:CircularProgressIndicator());
            final docs=snapshot.data!.docs;
            if(docs.isEmpty) return Text(t('এখনো যাচাইকৃত তথ্য নেই।','No verified listings yet.'));
            return Column(children:docs.map((doc){
              final data=doc.data();
              return Card(child:ListTile(
                title:Text((data[widget.english?'titleEn':'titleBn']??data['titleBn']??'').toString()),
                subtitle:Text((data[widget.english?'descriptionEn':'descriptionBn']??data['descriptionBn']??'').toString()),
              ));
            }).toList());
          },
        )
    ])
  )));}
  @override Widget build(BuildContext context){
    final cs=Theme.of(context).colorScheme;
    final visible=services.where((s)=>(tab!=1||saved.contains(s.en))&&(s.bn.contains(query)||s.en.toLowerCase().contains(query.toLowerCase()))).toList();
    return Scaffold(
      appBar:AppBar(title:Text(Brand.name,style:GoogleFonts.manrope(fontWeight:FontWeight.w800)),actions:[IconButton(tooltip:t('ভাষা','Language'),onPressed:widget.onLanguage,icon:const Icon(Icons.translate)),IconButton(tooltip:t('থিম','Theme'),onPressed:widget.onTheme,icon:Icon(widget.dark?Icons.light_mode_outlined:Icons.dark_mode_outlined))]),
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
            Container(padding:const EdgeInsets.all(26),decoration:BoxDecoration(color:Brand.green,borderRadius:BorderRadius.circular(26)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              const Icon(Icons.hub_outlined,color:Color(0xFFD4AF37),size:34),
              const SizedBox(height:18),
              Text(t('এক অ্যাপে পুরো মীরসরাই।','One app. One community.'),style:(widget.english?GoogleFonts.manrope():GoogleFonts.anekBangla()).copyWith(color:Colors.white,fontSize:30,fontWeight:FontWeight.w700)),
              const SizedBox(height:8),Text(t('সেবা, তথ্য ও নতুন সম্ভাবনা।','Services, information and opportunities.'),style:const TextStyle(color:Color(0xFFD4E8DE)))
            ])),
            const SizedBox(height:20),
          ],
          TextField(key:ValueKey(tab),onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(hintText:t('সেবা খুঁজুন','Search services'),prefixIcon:const Icon(Icons.search),filled:true,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none))),
          const SizedBox(height:22),
          Text(tab==1?t('সংরক্ষিত সেবা','Saved services'):t('সকল সেবা','All services'),style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700)),
          if(visible.isEmpty)Padding(padding:const EdgeInsets.all(20),child:Text(t('কোনো সেবা পাওয়া যায়নি','No services found')))
        ])),
        SliverPadding(padding:const EdgeInsets.fromLTRB(20,0,20,24),sliver:SliverGrid(delegate:SliverChildBuilderDelegate((context,i){
          final s=visible[i];
          return Card(elevation:0,clipBehavior:Clip.antiAlias,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20),side:BorderSide(color:cs.outlineVariant)),child:InkWell(onTap:()=>open(s),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:cs.primaryContainer,borderRadius:BorderRadius.circular(14)),child:Icon(s.icon,color:cs.onPrimaryContainer)),const Spacer(),IconButton(tooltip:t('সংরক্ষণ','Save'),onPressed:()=>toggle(s),icon:Icon(saved.contains(s.en)?Icons.bookmark:Icons.bookmark_border),iconSize:20)]),
            const Spacer(),Text(t(s.bn,s.en),maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w600)),
          ]))));
        },childCount:visible.length),gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:220,mainAxisExtent:166,crossAxisSpacing:10,mainAxisSpacing:10)))
      ])),
      bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState((){tab=i;query='';}),destinations:[
        NavigationDestination(icon:const Icon(Icons.home_outlined),selectedIcon:const Icon(Icons.home),label:t('হোম','Home')),
        NavigationDestination(icon:const Icon(Icons.bookmark_outline),label:t('সংরক্ষিত','Saved')),
        NavigationDestination(icon:const Icon(Icons.settings_outlined),label:t('সেটিংস','Settings'))
      ]),
    );
  }
}

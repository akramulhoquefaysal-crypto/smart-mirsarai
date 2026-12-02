import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'notifications.dart';
import 'account.dart';
import 'onboarding.dart';
import 'brand_logo.dart';
import 'directory_page.dart';
import 'healthcare_page.dart';
import 'transport_page.dart';
import 'premium_theme.dart';
import 'job_workspace.dart';
import 'weather_page.dart';
import 'weather_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const key = String.fromEnvironment('FIREBASE_API_KEY');
  try {
    try { await Firebase.initializeApp(); }
    catch (_) {
      if (key.isEmpty) rethrow;
      await Firebase.initializeApp(options: const FirebaseOptions(
        apiKey: key,
        appId: '1:367750935783:android:bbaa90e11bc3b3ffd6de42',
        messagingSenderId: '367750935783',
        projectId: 'smart-mirsarai',
        storageBucket: 'smart-mirsarai.firebasestorage.app',
      ));
    }
  } catch (e) {
    debugPrint('Firebase initialization failed: '+e.runtimeType.toString());
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(SmartApp(prefs: prefs));
}
class Brand {
  static const name = 'Smart Mirsarai';
  static const green = forest;
  static const cream = ivory;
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
  bool guest=false;
  late bool welcomed = widget.prefs.getBool('welcomed') ?? false;
  late bool dark = widget.prefs.getBool('dark') ?? false;
  late bool english = widget.prefs.getBool('english') ?? false;
  ThemeData theme(Brightness b)=>premiumTheme(b,english);
  @override Widget build(BuildContext context)=>MaterialApp(
    title:Brand.name,debugShowCheckedModeBanner:false,
    localizationsDelegates:GlobalMaterialLocalizations.delegates,
    supportedLocales:const [Locale('en'),Locale('bn')],
    locale:Locale(english?'en':'bn'),
    theme:theme(Brightness.light),darkTheme:theme(Brightness.dark),themeMode:dark?ThemeMode.dark:ThemeMode.light,
    home:!welcomed?Welcome(english:english,onLanguage:(){setState(()=>english=!english);widget.prefs.setBool('english',english);},onDone:(){setState(()=>welcomed=true);widget.prefs.setBool('welcomed',true);}):Firebase.apps.isEmpty?Home(prefs:widget.prefs,english:english,dark:dark,onLanguage:(){setState(()=>english=!english);widget.prefs.setBool('english',english);},onTheme:(){setState(()=>dark=!dark);widget.prefs.setBool('dark',dark);}):StreamBuilder<User?>(stream:FirebaseAuth.instance.authStateChanges(),builder:(context,snapshot){
      if(snapshot.connectionState==ConnectionState.waiting)return const Scaffold(body:Center(child:CircularProgressIndicator()));
      if(snapshot.data==null&&!guest)return AccountPage(english:english,categories:services.map((s)=>s.en).toList(),onGuest:()=>setState(()=>guest=true));
      return Home(prefs:widget.prefs,english:english,dark:dark,onLanguage:(){setState(()=>english=!english);widget.prefs.setBool('english',english);},onTheme:(){setState(()=>dark=!dark);widget.prefs.setBool('dark',dark);});
    }),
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
  StreamSubscription<RemoteMessage>? notificationSubscription,weatherOpenSubscription;
  bool alertRouteOpen=false;
  void transport()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>TransportPage(prefs:widget.prefs,english:widget.english)));
  void weather()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>WeatherPage(prefs:widget.prefs,english:widget.english)));
  Future<void> openAlert(RemoteMessage message)async{if(!mounted||message.data['type']!='weather'||alertRouteOpen)return;alertRouteOpen=true;try{await Navigator.of(context).push(MaterialPageRoute(builder:(_)=>DisasterPage(english:widget.english,prefs:widget.prefs,alertId:message.data['alertId'])));}finally{alertRouteOpen=false;}}
  @override void initState(){super.initState();notificationSubscription=listenForPublicUpdates(widget.prefs,(message){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));});if(Firebase.apps.isNotEmpty){weatherOpenSubscription=FirebaseMessaging.onMessageOpenedApp.listen(openAlert);FirebaseMessaging.instance.getInitialMessage().then((m){if(m!=null&&mounted)WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)openAlert(m);});}).catchError((_){ });}}
  @override void dispose(){notificationSubscription?.cancel();weatherOpenSubscription?.cancel();super.dispose();}
  int tab=0;
  String query='';
  late Set<String> saved=(widget.prefs.getStringList('saved')??[]).toSet();
  String t(String bn,String en)=>widget.english?en:bn;
  void toggle(Service s){setState((){if(!saved.add(s.en))saved.remove(s.en);});widget.prefs.setStringList('saved',saved.toList());}
  void account()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>AccountPage(english:widget.english,categories:services.map((s)=>s.en).toList())));
  void open(Service s)=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>s.en=='Healthcare'?HealthcarePage(english:widget.english,prefs:widget.prefs):DirectoryPage(category:s.en,title:t(s.bn,s.en),description:t(s.description,'Local directory information for '+s.en+'.'),index:services.indexOf(s)+1,english:widget.english,prefs:widget.prefs)));
  @override Widget build(BuildContext context){
    final cs=Theme.of(context).colorScheme;
    final visible=services.where((s)=>(tab!=1||saved.contains(s.en))&&(s.bn.contains(query)||s.en.toLowerCase().contains(query.toLowerCase()))).toList();
    return Scaffold(
      appBar:AppBar(title:Row(children:[const BrandLogo(size:38),const SizedBox(width:10),Flexible(child:Text(Brand.name,overflow:TextOverflow.ellipsis,style:TextStyle(fontFamily:'Manrope',fontWeight:FontWeight.w700,fontSize:20,letterSpacing:-1)))]),actions:[IconButton(tooltip:t('লগইন / অ্যাকাউন্ট','Login / account'),onPressed:account,icon:const Icon(Icons.person_outline))]),
      body:SafeArea(child:tab==2?ListView(padding:const EdgeInsets.all(20),children:[
        Text(t('সেটিংস','Settings'),style:Theme.of(context).textTheme.headlineMedium),
        SwitchListTile(title:Text(t('ইংরেজি ভাষা','English')),value:widget.english,onChanged:(_)=>widget.onLanguage()),
        SwitchListTile(title:Text(t('ডার্ক মোড','Dark mode')),value:widget.dark,onChanged:(_)=>widget.onTheme()),
        NotificationSetting(prefs:widget.prefs,english:widget.english),
        ListTile(leading:const Icon(Icons.notifications_outlined),title:Text(t('আবহাওয়া সতর্কতা সেটিংস','Weather alert settings')),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>WeatherPreferences(prefs:widget.prefs,english:widget.english)))),
        ListTile(leading:const Icon(Icons.privacy_tip_outlined),title:Text(t('গোপনীয়তা ও তথ্য','Privacy & information')),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>Scaffold(appBar:AppBar(title:Text(t('গোপনীয়তা','Privacy'))),body:ListView(padding:const EdgeInsets.all(24),children:[
          Text(t('সাধারণ তথ্য দেখতে অ্যাকাউন্ট লাগে না। ভাষা, থিম ও সংরক্ষিত সেবা ফোনে থাকে। ঐচ্ছিক নোটিফিকেশন চালু করলে Firebase Cloud Messaging ডিভাইসের একটি নিবন্ধন টোকেন ব্যবহার করে। ব্যক্তিগত রক্তদাতা বা রোগীর তথ্য প্রকাশ করা হয় না। তথ্যসূত্রের বর্তমান অবস্থা যাচাই করুন।','No account is required to browse. Language, theme and saved categories are stored on your device. Optional notifications use a Firebase Cloud Messaging registration token. Private donor or patient data is not published. Confirm current information with its source.'))
        ]))))),
        const ListTile(title:Text('Smart Mirsarai'),subtitle:Text('1.8.0 • Preview')),
        ListTile(leading:const Icon(Icons.work_history_outlined),title:Text(t('আমার চাকরি ও আবেদন','My jobs & applications')),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>JobWorkspacePage(prefs:widget.prefs,english:widget.english)))),
        ListTile(leading:const Icon(Icons.person_outline),title:Text(t('লগইন ও অ্যাডমিন প্যানেল','Login & admin dashboard')),onTap:account),
        ListTile(title:Text(t('Firebase সংযোগ','Firebase connection')),subtitle:Text(Firebase.apps.isEmpty?t('কনফিগারেশন অনুপলব্ধ','Configuration unavailable'):t('প্রাথমিক সংযোগ তৈরি হয়েছে','Initialized (live access not yet verified)')))
      ]):CustomScrollView(slivers:[
        SliverPadding(padding:const EdgeInsets.all(20),sliver:SliverList.list(children:[
          if(tab==0)...[
            Row(children:[Icon(Icons.location_on_outlined,color:cs.primary),const SizedBox(width:8),Text(t('মীরসরাই, চট্টগ্রাম','Mirsarai, Chattogram'))]),
            const SizedBox(height:18),
            Container(padding:const EdgeInsets.all(26),decoration:BoxDecoration(color:Brand.green,borderRadius:BorderRadius.circular(8)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('MIRSARAI  /  CHATTOGRAM',style:TextStyle(fontFamily:'Manrope',color:const Color(0xFFC4A36A),fontSize:11,fontWeight:FontWeight.w700,letterSpacing:1.4)),
              const SizedBox(height:20),
              Text(t('আপনার মীরসরাই।\nআপনার হাতের মুঠোয়।','Your Mirsarai.\nAt your fingertips.'),style:(widget.english?const TextStyle(fontFamily:'Manrope'):const TextStyle(fontFamily:'HindSiliguri')).copyWith(color:Colors.white,fontSize:32,fontWeight:FontWeight.w600)),
              const SizedBox(height:8),Text(t('প্রয়োজনীয় তথ্য ও সেবা, এক জায়গায়।','Essential services and information in one place.'),style:const TextStyle(color:Color(0xFFD4E8DE)))
            ])),
            const SizedBox(height:20),
            Entrance(child:Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:weather,child:Padding(padding:const EdgeInsets.all(16),child:Row(children:[Container(width:48,height:48,decoration:BoxDecoration(color:cs.primaryContainer,borderRadius:BorderRadius.circular(12)),child:Icon(Icons.cloud_outlined,color:cs.onPrimaryContainer,size:28)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t('আবহাওয়া ও দুর্যোগ সতর্কতা','Weather & disaster alerts'),style:Theme.of(context).textTheme.titleMedium),Text(t('২৪ ঘণ্টা ও ৭ দিনের পূর্বাভাস • ভূমিকম্পের তথ্য','24-hour & 7-day forecast · earthquake information'),style:Theme.of(context).textTheme.bodySmall)])),Icon(Icons.chevron_right,color:cs.primary)]))))),
            const SizedBox(height:12),Entrance(child:Card(child:ListTile(leading:Icon(Icons.directions_bus_outlined,color:cs.primary,size:30),title:Text(t('যাতায়াত ও পরিবহন','Transport & routes'),style:Theme.of(context).textTheme.titleMedium),subtitle:Text(t('স্থানীয় ভাড়া, রুট ও কাউন্টার','Local fares, routes & counters')),trailing:const Icon(Icons.chevron_right),onTap:transport))),
            const SizedBox(height:12),Text(t('দ্রুত সেবা','Quick access'),style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
            Wrap(spacing:8,runSpacing:8,children:[for(final i in [8,0,5,4,9]) ActionChip(avatar:Icon(services[i].icon,size:19),label:Text(t(services[i].bn,services[i].en)),onPressed:()=>open(services[i]))]),
            const SizedBox(height:16),
          ],
          TextField(key:ValueKey(tab),onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(hintText:t('সেবা খুঁজুন','Search services'),prefixIcon:const Icon(Icons.search),filled:false,border:OutlineInputBorder(borderRadius:BorderRadius.circular(8),borderSide:BorderSide(color:cs.outlineVariant)))),
          const SizedBox(height:22),
          Text(tab==1?t('সংরক্ষিত সেবা','Saved services'):t('সকল সেবা','All services'),style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700)),
          if(visible.isEmpty)Padding(padding:const EdgeInsets.all(20),child:Text(t('কোনো সেবা পাওয়া যায়নি','No services found')))
        ])),
        SliverPadding(padding:const EdgeInsets.fromLTRB(24,0,24,24),sliver:SliverList(delegate:SliverChildBuilderDelegate((context,i){
          final service=visible[i];
          return Entrance(child:Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>open(service),child:Padding(padding:const EdgeInsets.symmetric(horizontal:14,vertical:14),child:Row(children:[
            Container(width:48,height:48,decoration:BoxDecoration(color:cs.primaryContainer,borderRadius:BorderRadius.circular(12)),child:Icon(service.icon,size:24,color:cs.onPrimaryContainer)),
            const SizedBox(width:12),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(t(service.bn,service.en),style:Theme.of(context).textTheme.titleMedium),
              Text(t(service.description,service.bn),style:Theme.of(context).textTheme.bodySmall,maxLines:2,overflow:TextOverflow.ellipsis)
            ])),
            IconButton(tooltip:t('সংরক্ষণ','Save'),onPressed:()=>toggle(service),icon:Icon(saved.contains(service.en)?Icons.bookmark:Icons.bookmark_border,size:20)),
            Icon(Icons.chevron_right,size:20,color:cs.primary)
          ])))));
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

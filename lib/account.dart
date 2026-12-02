import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'admin.dart';
import 'brand_logo.dart';

class AccountPage extends StatefulWidget {
  final bool english;
  final List<String> categories;
  const AccountPage({super.key,required this.english,required this.categories});
  @override State<AccountPage> createState()=>_AccountPageState();
}
class _AccountPageState extends State<AccountPage>{
  final email=TextEditingController(),password=TextEditingController();
  bool busy=false,hide=true;
  String message='';
  String t(String bn,String en)=>widget.english?en:bn;
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
  Future<void> signIn({bool reset=false}) async {
    if(busy)return;
    if(email.text.trim().isEmpty||(!reset&&password.text.isEmpty)){setState(()=>message=t('ইমেইল ও পাসওয়ার্ড দিন।','Enter your email and password.'));return;}
    setState((){busy=true;message='';});
    try{
      if(reset){await FirebaseAuth.instance.sendPasswordResetEmail(email:email.text.trim());if(mounted)setState(()=>message=t('অ্যাকাউন্ট থাকলে রিসেট ইমেইল পাঠানো হবে।','If the account exists, a reset email will be sent.'));}
      else{await FirebaseAuth.instance.signInWithEmailAndPassword(email:email.text.trim(),password:password.text);password.clear();}
    }on FirebaseAuthException catch(e){if(mounted)setState(()=>message=t('লগইন সম্ভব হয়নি। ','Sign-in failed. ')+e.code);}
    catch(_){if(mounted)setState(()=>message=t('সংযোগ পরীক্ষা করুন।','Check your connection.'));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    return Scaffold(appBar:AppBar(title:Text(t('আমার অ্যাকাউন্ট','My account'))),body:SafeArea(child:Firebase.apps.isEmpty?Center(child:Padding(padding:const EdgeInsets.all(24),child:Text(t('Firebase সংযোগ নেই। এই APK-এর কনফিগারেশন পরীক্ষা করতে হবে। সাধারণ সেবা লগইন ছাড়াই ব্যবহার করুন।','Firebase is unavailable in this build. Check the APK configuration. Public services remain available without login.')))):StreamBuilder<User?>(stream:FirebaseAuth.instance.authStateChanges(),builder:(context,snapshot){
      if(snapshot.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      final user=snapshot.data;
      return ListView(padding:const EdgeInsets.all(24),children:[
        const Align(alignment:Alignment.centerLeft,child:BrandLogo(size:76)),const SizedBox(height:24),
        Text(user==null?t('স্বাগতম','Welcome back'):t('অ্যাকাউন্ট','Account'),style:Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height:16),
        if(user==null)...[
          Text(t('বিদ্যমান অ্যাকাউন্ট দিয়ে লগইন করুন। সাধারণ তথ্য দেখতে লগইন দরকার নেই।','Sign in with your existing account. Browsing does not require an account.')),
          const SizedBox(height:20),TextField(controller:email,keyboardType:TextInputType.emailAddress,autofillHints:const [AutofillHints.email],decoration:const InputDecoration(labelText:'Email',border:OutlineInputBorder())),
          const SizedBox(height:12),TextField(controller:password,obscureText:hide,decoration:InputDecoration(labelText:t('পাসওয়ার্ড','Password'),border:const OutlineInputBorder(),suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility_outlined:Icons.visibility_off_outlined)))),
          const SizedBox(height:16),FilledButton(onPressed:busy?null:()=>signIn(),child:Text(t('লগইন','Sign in'))),TextButton(onPressed:busy?null:()=>signIn(reset:true),child:Text(t('পাসওয়ার্ড ভুলে গেছেন?','Forgot password?'))),Text(message)
        ]else...[
          Text(user.email??''),const SizedBox(height:16),
          FilledButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AdminPage(categories:widget.categories))),icon:const Icon(Icons.admin_panel_settings_outlined),label:Text(t('অ্যাডমিন প্যানেল','Admin dashboard'))),
          OutlinedButton(onPressed:()=>FirebaseAuth.instance.signOut(),child:Text(t('লগআউট','Sign out')))
        ]
      ]);
    })));
  }
}

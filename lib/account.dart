import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'admin.dart';
import 'brand_logo.dart';

class AccountPage extends StatefulWidget {
  final bool english;
  final List<String> categories;
  final VoidCallback? onGuest;
  const AccountPage({super.key,required this.english,required this.categories,this.onGuest});
  @override State<AccountPage> createState()=>_AccountPageState();
}
class _AccountPageState extends State<AccountPage>{
  final email=TextEditingController(),password=TextEditingController();
  bool busy=false,hide=true,register=false;
  String message='';
  String t(String bn,String en)=>widget.english?en:bn;
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
  Future<void> signIn({bool reset=false}) async {
    if(busy)return;
    if(email.text.trim().isEmpty||(!reset&&password.text.isEmpty)){setState(()=>message=t('ইমেইল ও পাসওয়ার্ড দিন।','Enter your email and password.'));return;}
    setState((){busy=true;message='';});
    try{
      if(reset){await FirebaseAuth.instance.sendPasswordResetEmail(email:email.text.trim());if(mounted)setState(()=>message=t('অ্যাকাউন্ট থাকলে রিসেট ইমেইল পাঠানো হবে।','If the account exists, a reset email will be sent.'));}
      else if(register){if(password.text.length<8){if(mounted)setState(()=>message=t('কমপক্ষে ৮ অক্ষরের পাসওয়ার্ড দিন।','Use at least 8 characters.'));return;} final result=await FirebaseAuth.instance.createUserWithEmailAndPassword(email:email.text.trim(),password:password.text);await result.user?.sendEmailVerification();if(mounted)password.clear();}
      else{await FirebaseAuth.instance.signInWithEmailAndPassword(email:email.text.trim(),password:password.text);if(mounted)password.clear();}
    }on FirebaseAuthException catch(e){if(mounted)setState(()=>message=t('লগইন সম্ভব হয়নি। ','Sign-in failed. ')+e.code);}
    catch(_){if(mounted)setState(()=>message=t('সংযোগ পরীক্ষা করুন।','Check your connection.'));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    return Scaffold(appBar:AppBar(title:Text(t('আমার অ্যাকাউন্ট','My account'))),body:SafeArea(child:Firebase.apps.isEmpty?Center(child:Padding(padding:const EdgeInsets.all(24),child:Text(t('Firebase সংযোগ নেই। এই APK-এর কনফিগারেশন পরীক্ষা করতে হবে। সাধারণ সেবা লগইন ছাড়াই ব্যবহার করুন।','Firebase is unavailable in this build. Check the APK configuration. Public services remain available without login.')))):StreamBuilder<User?>(stream:FirebaseAuth.instance.authStateChanges(),builder:(context,snapshot){
      if(snapshot.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      final user=snapshot.data;
      return ListView(padding:const EdgeInsets.all(24),children:[
        const Center(child:BrandLogo(size:104)),const SizedBox(height:24),
        Text('Smart Mirsarai',textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700)),
        Text(user==null?(register?t('অ্যাকাউন্ট তৈরি করুন','Create account'):t('লগইন করুন','Sign in')):t('অ্যাকাউন্ট','Account'),style:Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height:16),
        if(user==null)...[
          Text(t('নিজের ইমেইল আইডি ও পাসওয়ার্ড ব্যবহার করুন।','Use your own email ID and password.')),
          const SizedBox(height:20),TextField(controller:email,keyboardType:TextInputType.emailAddress,autofillHints:const [AutofillHints.email],decoration:const InputDecoration(labelText:'Email',border:OutlineInputBorder())),
          const SizedBox(height:12),TextField(controller:password,obscureText:hide,decoration:InputDecoration(labelText:t('পাসওয়ার্ড','Password'),border:const OutlineInputBorder(),suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility_outlined:Icons.visibility_off_outlined)))),
          const SizedBox(height:16),FilledButton(onPressed:busy?null:()=>signIn(),child:Text(register?t('অ্যাকাউন্ট তৈরি','Create account'):t('লগইন','Sign in'))),TextButton(onPressed:busy?null:()=>setState((){register=!register;message='';}),child:Text(register?t('আগেই অ্যাকাউন্ট আছে? লগইন','Already registered? Sign in'):t('নতুন অ্যাকাউন্ট তৈরি করুন','Create a new account'))),TextButton(onPressed:busy?null:()=>signIn(reset:true),child:Text(t('পাসওয়ার্ড ভুলে গেছেন?','Forgot password?'))),Text(message),if(widget.onGuest!=null)OutlinedButton(onPressed:widget.onGuest,child:Text(t('অতিথি হিসেবে জরুরি ও সাধারণ সেবা দেখুন','Browse public and emergency services as guest')))
        ]else...[
          Text(user.email??''),const SizedBox(height:16),
          if(!user.emailVerified)OutlinedButton(onPressed:busy?null:()async{try{await user.sendEmailVerification();if(mounted)setState(()=>message=t('যাচাইকরণ ইমেইল পাঠানো হয়েছে।','Verification email sent.'));}catch(_){if(mounted)setState(()=>message=t('ইমেইল পাঠানো যায়নি।','Unable to send email.'));}},child:Text(t('ইমেইল যাচাই করুন','Verify email'))),Text(message),
          FutureBuilder<IdTokenResult>(future:user.getIdTokenResult(),builder:(context,token)=>token.data?.claims?['admin']==true?FilledButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AdminPage(categories:widget.categories))),icon:const Icon(Icons.admin_panel_settings_outlined),label:Text(t('অ্যাডমিন প্যানেল','Admin dashboard'))):const SizedBox.shrink()),
          OutlinedButton(onPressed:()=>FirebaseAuth.instance.signOut(),child:Text(t('লগআউট','Sign out')))
        ]
      ]);
    })));
  }
}

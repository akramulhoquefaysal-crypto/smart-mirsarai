import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'premium_theme.dart';

class ExamService {
 final String bn,en,descriptionBn,descriptionEn,url;
 final IconData icon;
 final Color color;
 const ExamService(this.bn,this.en,this.descriptionBn,this.descriptionEn,this.url,this.icon,this.color);
}
const examServices=[
 ExamService('এসএসসি ফলাফল','SSC results','এসএসসি ও সমমানের ফলাফল দেখতে শিক্ষা বোর্ডের পোর্টাল খুলুন।','Open the board portal for SSC and equivalent results.','https://educationboardresults.gov.bd/v2/home',Icons.school_outlined,forest),
 ExamService('এইচএসসি ফলাফল','HSC results','এইচএসসি ও সমমানের ফলাফল বোর্ডের ওয়েবসাইটে দেখুন।','View HSC and equivalent results on the board website.','https://educationboardresults.gov.bd/v2/home',Icons.menu_book_outlined,emerald),
 ExamService('অনার্স ফলাফল','Honours results','জাতীয় বিশ্ববিদ্যালয়ের ফলাফল সেবা থেকে পরীক্ষার ফলাফল দেখুন।','Use National University’s official result service.','https://www.nu.ac.bd/online-service.php',Icons.workspace_premium_outlined,forest),
 ExamService('ডিগ্রি ফলাফল','Degree results','জাতীয় বিশ্ববিদ্যালয়ের ফলাফল সেবা খুলুন।','Open the National University result service.','https://www.nu.ac.bd/online-service.php',Icons.description_outlined,emerald),
 ExamService('বিশ্ববিদ্যালয় ভর্তি তথ্য','University admission','জাতীয় বিশ্ববিদ্যালয়ের ভর্তি বিজ্ঞপ্তি দেখুন।','View National University admission notices.','https://www.nu.ac.bd/',Icons.account_balance_outlined,forest),
 ExamService('অন্যান্য বোর্ড ফলাফল','Other board examinations','দাখিল, আলিম ও সমমানের পরীক্ষার ফলাফল।','Dakhil, Alim and equivalent board results.','https://eboardresults.com/v2/home',Icons.fact_check_outlined,emerald),
];
bool officialExamUrl(String value){
 final u=Uri.tryParse(value);
 return u!=null&&u.scheme=='https'&&u.userInfo.isEmpty&&const {'educationboardresults.gov.bd','www.educationboardresults.gov.bd','eboardresults.com','www.nu.ac.bd'}.contains(u.host);
}
class ExamServices extends StatelessWidget{
 final bool english;
 const ExamServices({super.key,required this.english});
 String t(String bn,String en)=>english?en:bn;
 @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Text(t('পরীক্ষার ফলাফল ও ভর্তি','Examination results & admission'),style:Theme.of(context).textTheme.titleLarge),
 const SizedBox(height:6),Text(t('ফলাফল সরাসরি অ্যাপে নয়। সরকারি ও সংশ্লিষ্ট বোর্ডের ওয়েবসাইটে দেখুন।','Results are not displayed in the app. Open official websites.')),
 const SizedBox(height:16),
 for(final s in examServices)Entrance(child:Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(width:48,height:48,decoration:BoxDecoration(color:s.color,borderRadius:BorderRadius.circular(12)),child:Icon(s.icon,color:Colors.white)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t(s.bn,s.en),style:Theme.of(context).textTheme.titleMedium),const SizedBox(height:4),Text(t(s.descriptionBn,s.descriptionEn))]))]),
 const SizedBox(height:12),SizedBox(width:double.infinity,child:OutlinedButton.icon(icon:const Icon(Icons.open_in_new,size:18),label:Text(t('অফিশিয়াল ওয়েবসাইট','Open official website')),onPressed:()async{if(!officialExamUrl(s.url))return;try{if(await launchUrl(Uri.parse(s.url),mode:LaunchMode.externalApplication))return;}catch(_){}if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('ওয়েবসাইট খোলা যায়নি।','Unable to open website.'))));}))
 ]))))
 ]);
}

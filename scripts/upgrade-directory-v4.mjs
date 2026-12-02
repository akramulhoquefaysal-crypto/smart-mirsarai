import {initializeApp, applicationDefault} from 'firebase-admin/app';
import {getFirestore, FieldValue, Timestamp} from 'firebase-admin/firestore';
import {readFile} from 'node:fs/promises';
const rows=JSON.parse(await readFile(new URL('../data/mirsarai-seed.json',import.meta.url),'utf8'));
const previousIds=new Set(["emergency-999","child-1098","women-109","citizen-333","nid-105","acc-106","agri-16123","agri-directory","health-789","health-793","health-21009","health-31849","health-790","health-791","health-38639","bepza-1","bepza-2","tai-ma","songshin","annray","wraptox","deltaport","park","huarun","sunshine","ecolet","maf-admin","blood-organization","education-banbeis","education-emis","education-madrasa","gov-upazila","gov-union","bawachara","muhuri","health-14048","health-38012","health-40247","jibin","flourish","dc-industry","coastal-forest","mahamaya","karerhat-forest","edu-upazila","health-18939","health-3617","health-24807","health-35996","health-3612","health-18947","edu-104658","edu-104659","edu-104661","gov-land","gov-office-directory","gov-unions-directory","tourism-directory"]);
const v2Ids=new Set(["emergency-999","child-1098","women-109","citizen-333","nid-105","acc-106","agri-16123","agri-directory","health-789","health-793","health-21009","health-31849","health-790","health-791","health-38639","bepza-1","bepza-2","tai-ma","songshin","annray","wraptox","deltaport","park","huarun","sunshine","ecolet","maf-admin","blood-organization","education-banbeis","education-emis","education-madrasa","gov-upazila","gov-union","bawachara","muhuri","health-14048","health-38012","health-40247","jibin","flourish","dc-industry","coastal-forest","mahamaya","karerhat-forest","edu-upazila","health-18939","health-3617","health-24807","health-35996","health-3612","health-18947","edu-104658","edu-104659","edu-104661","gov-land","gov-office-directory","gov-unions-directory","tourism-directory","edu-104591","edu-104592","edu-104593","edu-104594","edu-104595","edu-104596","edu-104597","edu-104598","edu-104599","edu-104600","edu-104601","edu-104602","edu-104603","edu-104604","edu-104605","edu-104606","edu-104607","edu-104608","edu-104609","edu-104611","edu-104612","edu-104613","edu-104614","edu-104615","edu-104616","edu-104617","edu-104618","edu-104619","edu-104620","edu-104621","edu-104622","edu-104623","edu-104624","edu-104625","edu-104626","edu-104627","edu-104628","edu-104629","edu-104630","edu-104631","edu-104632","edu-104633","edu-131260","edu-131377","edu-133949","edu-133968","edu-134396","edu-134897","edu-134898","edu-134903","edu-134904","edu-137582","job-store-1561355"]);
const v3Ids=new Set(["emergency-999","child-1098","women-109","citizen-333","nid-105","acc-106","agri-16123","agri-directory","health-789","health-793","health-21009","health-31849","health-790","health-791","health-38639","bepza-1","bepza-2","tai-ma","songshin","annray","wraptox","deltaport","park","huarun","sunshine","ecolet","maf-admin","blood-organization","education-banbeis","education-emis","education-madrasa","gov-upazila","gov-union","bawachara","muhuri","health-14048","health-38012","health-40247","jibin","flourish","dc-industry","coastal-forest","mahamaya","karerhat-forest","edu-upazila","health-18939","health-3617","health-24807","health-35996","health-3612","health-18947","edu-104658","edu-104659","edu-104661","gov-land","gov-office-directory","gov-unions-directory","tourism-directory","edu-104591","edu-104592","edu-104593","edu-104594","edu-104595","edu-104596","edu-104597","edu-104598","edu-104599","edu-104600","edu-104601","edu-104602","edu-104603","edu-104604","edu-104605","edu-104606","edu-104607","edu-104608","edu-104609","edu-104611","edu-104612","edu-104613","edu-104614","edu-104615","edu-104616","edu-104617","edu-104618","edu-104619","edu-104620","edu-104621","edu-104622","edu-104623","edu-104624","edu-104625","edu-104626","edu-104627","edu-104628","edu-104629","edu-104630","edu-104631","edu-104632","edu-104633","edu-131260","edu-131377","edu-133949","edu-133968","edu-134396","edu-134897","edu-134898","edu-134903","edu-134904","edu-137582","job-store-1561355","edu-131821","edu-104656","edu-104639","edu-104649","edu-104650","edu-131880","edu-131835","edu-104648","edu-104634","edu-104645","edu-104642","edu-104638","edu-104647","edu-134397","edu-134398","edu-131827","edu-104646","edu-104653","edu-104641","edu-104643","edu-104640","edu-104644","edu-104635","edu-104636","edu-104637","edu-104651","edu-104655","edu-104657","edu-104654","edu-104662","edu-104660","edu-104610","primary-140238","primary-140253","primary-140244","primary-140242","primary-140240","primary-168383","primary-140241","primary-140271","primary-140267","primary-168382","primary-168432","primary-140270","primary-140274","primary-140342"]);
const previousMaf={"id":"maf-admin","category":"Jobs","titleBn":"এক্সিকিউটিভ — অ্যাডমিনিস্ট্রেশন, MAF Shoes","titleEn":"Executive – Administration, MAF Shoes","descriptionBn":"পদ: এক্সিকিউটিভ — অ্যাডমিনিস্ট্রেশন। প্রতিষ্ঠান: MAF Shoes Limited। পদসংখ্যা ১। অভিজ্ঞতা অন্তত ৩ বছর। আবেদনের শেষ তারিখ ১৩ ডিসেম্বর ২০২৬। সরকারি দপ্তরের সঙ্গে সমন্বয়সহ প্রশাসনিক কাজ। বিস্তারিত যোগ্যতা ও বেতন বিজ্ঞপ্তিতে নিশ্চিত করুন।","descriptionEn":"National Special Economic Zone, Mirsharai. Deadline 13 December 2026. Check official eligibility requirements.","sourceUrl":"https://bdjobs.com/h/details/1561203?ln=1","published":true,"expiresAt":"2026-12-13T23:59:59+06:00","checkedOn":"2026-12-02","subcategory":"Administration","company":"MAF Shoes Limited","locationBn":"জাতীয় বিশেষ অর্থনৈতিক অঞ্চল, মীরসরাই","locationEn":"National Special Economic Zone, Mirsharai","vacancies":"1","experience":"At least 3 years","sourceType":"Job portal","applicationUrl":"https://bdjobs.com/h/details/1561203?ln=1"};
const starterDescriptions={"bawachara":["উপজেলার সরকারি পর্যটন তালিকায় উল্লেখ রয়েছে। বর্তমান প্রবেশ অনুমতি ও নিরাপত্তা যাচাই ছাড়া ভ্রমণ করবেন না।","Listed in the upazila tourism directory. Current access and safety are not confirmed."],"muhuri":["উপজেলার সরকারি পর্যটন তালিকায় উল্লেখ রয়েছে। বর্তমান প্রবেশ অনুমতি ও নিরাপত্তা যাচাই ছাড়া ভ্রমণ করবেন না।","Listed in the upazila tourism directory. Current access and safety are not confirmed."],"coastal-forest":["সরকারি পর্যটন তালিকায় সাহেরখালী এলাকায় উল্লেখ রয়েছে। বর্তমান প্রবেশের অনুমতি ও নিরাপত্তা যাচাই বাকি।","Listed in the official tourism directory in Saherkhali. Current access and safety unconfirmed."],"mahamaya":["সরকারি পর্যটন তালিকায় দুর্গাপুর এলাকায় উল্লেখ রয়েছে। বর্তমান প্রবেশের অনুমতি ও নিরাপত্তা যাচাই বাকি।","Listed in the official tourism directory in Durgapur. Current access and safety unconfirmed."],"karerhat-forest":["সরকারি পর্যটন তালিকায় করেরহাট এলাকায় উল্লেখ রয়েছে। বর্তমান প্রবেশের অনুমতি ও নিরাপত্তা যাচাই বাকি।","Listed in the official tourism directory in Karerhat. Current access and safety unconfirmed."],"tourism-directory":["উপজেলার পর্যটন তথ্যসূত্র। বর্তমান প্রবেশের অনুমতি বা নিরাপত্তা নিশ্চিত নয়; স্থানীয় কর্তৃপক্ষের নির্দেশনা অনুসরণ করুন।","Official tourism information directory. Access and safety have not been confirmed; follow local authority guidance."]};
const metaFields=['subcategory','company','vacancies','experience','qualification','salary','locationBn','locationEn','eiin','schoolCode','mapQuery','routeBn','routeEn','imageUrl','imageCredit','imageSourceUrl','sourceType','applicationUrl','phone'];
const ids=new Set();
for(const r of rows){
 if(ids.has(r.id)||!r.id||!r.titleBn||!r.titleEn||!r.sourceUrl.startsWith('https://'))throw Error('Invalid row '+r.id);
 ids.add(r.id);
}
if(rows.length>400||[...previousIds].some(id=>!ids.has(id)))throw Error('Invalid starter version');
const newRows=rows.filter(r=>!previousIds.has(r.id));
console.log('Validated '+rows.length+' rows; '+newRows.length+' new records. Existing records receive missing metadata only.');
if(!process.argv.includes('--apply'))process.exit(0);
const db=getFirestore(initializeApp({credential:applicationDefault(),projectId:'smart-mirsarai'}));
const marker=db.collection('directoryConfig').doc('upgrade-v4');
const v3Marker=db.collection('directoryConfig').doc('upgrade-v3');
const v2Marker=db.collection('directoryConfig').doc('upgrade-v2');
const status=db.collection('directoryConfig').doc('status');
await db.runTransaction(async tx=>{
 const config=await tx.get(status);
 if(config.data()?.initialized!==true)throw Error('Initialize the existing directory first.');
 const done=await tx.get(marker);
 const earlier=await tx.get(v2Marker);
 const third=await tx.get(v3Marker);
 const protectedIds=third.exists?v3Ids:earlier.exists?v2Ids:previousIds;
 if(done.exists){console.log('Already applied; no writes.');return;}
 const refs=rows.map(r=>db.collection('listings').doc(r.id));
 const docs=await tx.getAll(...refs);
 let created=0,enriched=0;
 for(let i=0;i<rows.length;i++){
   const r=rows[i], doc=docs[i];
   if(!doc.exists){
     if(protectedIds.has(r.id))continue; // never resurrect previously deleted records
     const {id,expiresAt,...data}=r;
     const expiry=expiresAt?new Date(expiresAt):null;
     tx.set(refs[i],{...data,published:r.published&&(!expiry||expiry.getTime()>Date.now()),expiresAt:expiry?Timestamp.fromDate(expiry):null,updatedAt:FieldValue.serverTimestamp()});
     created++;
   }else{
     const old=doc.data(), patch={};
     for(const k of metaFields)if(r[k]!==undefined&&old[k]===undefined)patch[k]=r[k];
     // Refresh only unchanged starter descriptions; do not overwrite administrator edits.
     const baseline=starterDescriptions[r.id];
     if(baseline && old.descriptionBn===baseline[0] && old.descriptionEn===baseline[1]) {patch.descriptionBn=r.descriptionBn;patch.descriptionEn=r.descriptionEn;}
     if(r.id==='maf-admin' && old.sourceUrl===previousMaf.sourceUrl && (old.applicationUrl===undefined || old.applicationUrl===previousMaf.applicationUrl)){
       for(const k of ['sourceUrl','applicationUrl','sourceType','descriptionBn','descriptionEn'])if(old[k]===undefined || old[k]===previousMaf[k])patch[k]=r[k];
     }
     if(Object.keys(patch).length){tx.update(refs[i],{...patch,updatedAt:FieldValue.serverTimestamp()});enriched++;}
   }
 }
 tx.set(marker,{completedAt:FieldValue.serverTimestamp(),created,enriched});
 console.log('Directory V4: '+created+' new records; '+enriched+' existing records enriched.');
});
console.log('Directory V4 migration completed.');

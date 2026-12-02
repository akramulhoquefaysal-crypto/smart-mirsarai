import {initializeApp, applicationDefault} from 'firebase-admin/app';
import {getFirestore, FieldValue, Timestamp} from 'firebase-admin/firestore';
import {readFile} from 'node:fs/promises';
const rows=JSON.parse(await readFile(new URL('../data/mirsarai-seed.json',import.meta.url),'utf8'));
const previousIds=new Set([
'emergency-999','child-1098','women-109','citizen-333','nid-105','acc-106','agri-16123','agri-directory','health-789','health-793','health-21009','health-31849','health-790','health-791','health-38639','bepza-1','bepza-2','tai-ma','songshin','annray','wraptox','deltaport','park','huarun','sunshine','ecolet','maf-admin','blood-organization','education-banbeis','education-emis','education-madrasa','gov-upazila','gov-union','bawachara','muhuri','health-14048','health-38012','health-40247','jibin','flourish','dc-industry','coastal-forest','mahamaya','karerhat-forest','edu-upazila','health-18939','health-3617','health-24807','health-35996','health-3612','health-18947','edu-104658','edu-104659','edu-104661','gov-land','gov-office-directory','gov-unions-directory','tourism-directory'
]);
const metaFields=['subcategory','company','vacancies','experience','qualification','salary','locationBn','locationEn','eiin','mapQuery','routeBn','routeEn','imageUrl','imageCredit','imageSourceUrl','sourceType','applicationUrl','phone'];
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
const marker=db.collection('directoryConfig').doc('upgrade-v2');
const status=db.collection('directoryConfig').doc('status');
await db.runTransaction(async tx=>{
 const config=await tx.get(status);
 if(config.data()?.initialized!==true)throw Error('Initialize the existing directory first.');
 const done=await tx.get(marker);
 if(done.exists){console.log('Already applied; no writes.');return;}
 const refs=rows.map(r=>db.collection('listings').doc(r.id));
 const docs=await tx.getAll(...refs);
 let created=0,enriched=0;
 for(let i=0;i<rows.length;i++){
   const r=rows[i], doc=docs[i];
   if(!doc.exists){
     if(previousIds.has(r.id))continue; // never resurrect previously deleted records
     const {id,expiresAt,...data}=r;
     const expiry=expiresAt?new Date(expiresAt):null;
     tx.set(refs[i],{...data,published:r.published&&(!expiry||expiry.getTime()>Date.now()),expiresAt:expiry?Timestamp.fromDate(expiry):null,updatedAt:FieldValue.serverTimestamp()});
     created++;
   }else{
     const old=doc.data(), patch={};
     for(const k of metaFields)if(r[k]!==undefined&&old[k]===undefined)patch[k]=r[k];
     if(Object.keys(patch).length){tx.update(refs[i],{...patch,updatedAt:FieldValue.serverTimestamp()});enriched++;}
   }
 }
 tx.set(marker,{completedAt:FieldValue.serverTimestamp(),created,enriched});
 console.log('Directory V2: '+created+' new records; '+enriched+' existing records enriched.');
});
console.log('Directory V2 migration completed.');

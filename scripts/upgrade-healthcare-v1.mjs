import {readFile} from 'node:fs/promises';
import {applicationDefault,initializeApp} from 'firebase-admin/app';
import {getFirestore,FieldValue,Timestamp} from 'firebase-admin/firestore';

const projectId='smart-mirsarai';
const apply=process.argv.includes('--apply');
const seed=JSON.parse(await readFile(new URL('../data/healthcare-seed.json',import.meta.url),'utf8'));
const oldSeed=JSON.parse(await readFile(new URL('../data/mirsarai-seed.json',import.meta.url),'utf8')).filter(r=>r.category==='Healthcare');
const kinds=new Set(['government','private','clinic','community','union','doctor','diagnostic','ambulance','pharmacy','maternal','notice','emergency']);
const states=new Set(['Verified','Cross-Checked','Unverified','Pending']);
const allowed=['category','kind','titleBn','titleEn','descriptionBn','descriptionEn','locationBn','locationEn','village','union','phone','phoneVerified','emergencyPhone','emergencyPhoneVerified','services','servicesBn','departments','tests','hours','specialty','workplace','qualification','chamber','schedule','fee','organizer','eventTime','registration','sourceUrl','extraSourceUrl','website','facebook','sourceType','checkedOn','registryId','secondaryRegistryId','mapPlaceId','latitude','longitude','alsoKinds','ambulanceListed','verification','published','expiresAt','appointmentEnabled','appointmentProviderId'];
function clean(row){return Object.fromEntries(allowed.filter(k=>row[k]!==undefined).map(k=>[k,row[k]]));}
function https(value){try{const u=new URL(value);return u.protocol==='https:'&&!u.username&&!u.password;}catch{return false;}}
function validate(row){
 if(!/^[a-zA-Z0-9_-]{1,100}$/.test(row.id)||row.category!=='Healthcare'||!kinds.has(row.kind)||!states.has(row.verification)||typeof row.published!=='boolean'||!row.titleBn?.trim()||!row.titleEn?.trim()||!https(row.sourceUrl)||!/^\d{4}-\d{2}-\d{2}$/.test(row.checkedOn)||row.appointmentEnabled===true)throw Error('Invalid seed row '+row.id);
 if(row.published&&row.verification==='Pending')throw Error('Pending public row '+row.id);
 if(row.phoneVerified&&(!['Verified','Cross-Checked'].includes(row.verification)||!/^(999|16163|16263|01[0-9]{9}|\+8801[0-9]{9}|0[0-9]{7,10})$/.test(row.phone)))throw Error('Invalid confirmed contact '+row.id);
 if((row.latitude==null)!==(row.longitude==null)||row.latitude!=null&&(!Number.isFinite(row.latitude)||!Number.isFinite(row.longitude)||row.latitude<22.55||row.latitude>23.05||row.longitude<91.2||row.longitude>91.85))throw Error('Invalid coordinate '+row.id);
}
const ids=new Set(),registry=new Set();
for(const row of seed){validate(row);if(ids.has(row.id))throw Error('Duplicate ID');ids.add(row.id);for(const key of ['registryId','secondaryRegistryId'])if(row[key]){if(registry.has(row[key]))throw Error('Duplicate registry ID');registry.add(row[key]);}}
console.log('Validated '+seed.length+' healthcare records; '+seed.filter(r=>r.published).length+' public candidates. No donor records.');
initializeApp({credential:applicationDefault(),projectId});
const db=getFirestore(),col=db.collection('healthDirectory'),marker=db.collection('healthConfig').doc('v1');
if((await marker.get()).exists){console.log('Healthcare migration already completed; no writes.');process.exit(0);}
const legacy=await db.collection('listings').where('category','==','Healthcare').get();
const legacyMap=new Map(legacy.docs.map(d=>[d.id,d.data()]));
const initialized=(await db.collection('directoryConfig').doc('status').get()).data()?.initialized===true;
const baseMap=new Map(oldSeed.map(r=>[r.id,r]));
const proposed=[];
let suppressed=0,review=0;
for(const r of seed){
 const base=baseMap.get(r.id),prev=legacyMap.get(r.id);
 if(base&&initialized&&!prev){suppressed++;continue;} // do not resurrect a legacy deletion
 let row=clean(r);
 if(base&&prev){
  if(prev.published===false)row.published=false;
  const changed=['titleBn','titleEn','descriptionBn','descriptionEn','sourceUrl'].some(k=>typeof prev[k]==='string'&&prev[k]!==base[k]);
  if(changed){ // preserve edits as review drafts, never attach old private contact details
   row={...row,...Object.fromEntries(['titleBn','titleEn','descriptionBn','descriptionEn','locationBn','locationEn'].filter(k=>typeof prev[k]==='string'&&prev[k].trim()).map(k=>[k,prev[k]])),sourceUrl:https(prev.sourceUrl)?prev.sourceUrl:r.sourceUrl,verification:'Pending',published:false,phone:'',phoneVerified:false,emergencyPhone:'',emergencyPhoneVerified:false,latitude:null,longitude:null,mapPlaceId:'',appointmentEnabled:false};review++;
  }
 }
 proposed.push({id:r.id,row});
}
for(const doc of legacy.docs){
 if(ids.has(doc.id))continue;
 const p=doc.data();
 if(!/^[a-zA-Z0-9_-]{1,100}$/.test(doc.id)||!https(p.sourceUrl)||!String(p.titleBn??'').trim()||!String(p.titleEn??'').trim()){review++;continue;}
 // Unknown legacy entries are preserved in the original collection and copied as review drafts.
 proposed.push({id:doc.id,row:{category:'Healthcare',kind:'clinic',titleBn:String(p.titleBn).slice(0,200),titleEn:String(p.titleEn).slice(0,200),descriptionBn:String(p.descriptionBn??'').slice(0,1800),descriptionEn:String(p.descriptionEn??'').slice(0,1800),locationBn:String(p.locationBn??'').slice(0,500),locationEn:String(p.locationEn??'').slice(0,500),sourceUrl:p.sourceUrl,sourceType:'Legacy listing — review required',checkedOn:'2026-12-02',verification:'Pending',published:false,appointmentEnabled:false,expiresAt:null}});review++;
}
const existing=await col.get(),existingIds=new Set(existing.docs.map(d=>d.id));
const queue=proposed.filter(x=>!existingIds.has(x.id));
console.log('Plan: '+queue.length+' create-only records; '+suppressed+' old deleted/missing IDs not restored; '+review+' legacy items require review; '+existingIds.size+' existing healthcare documents retained.');
if(!apply){console.log('Dry run only. Add --apply after review.');process.exit(0);}
for(let i=0;i<queue.length;i+=75){
 const chunk=queue.slice(i,i+75);
 await db.runTransaction(async tx=>{
  const refs=chunk.map(x=>col.doc(x.id));const snapshots=await tx.getAll(...refs);
  for(let j=0;j<chunk.length;j++){
   if(snapshots[j].exists)continue;
   const row=chunk[j].row;
   const audit=refs[j].collection('audit').doc('migration-v1');
   const expires=typeof row.expiresAt==='string'&&Number.isFinite(Date.parse(row.expiresAt))?Timestamp.fromDate(new Date(row.expiresAt)):null;
   const data={...row,expiresAt:expires,appointmentEnabled:false,appointmentProviderId:'',updatedAt:FieldValue.serverTimestamp(),auditId:audit.id};
   tx.create(refs[j],data);
   tx.create(audit,{action:'migration',actor:'server-migration-v1',before:{},after:row,at:FieldValue.serverTimestamp()});
  }
 });
}
await marker.set({version:1,completedAt:FieldValue.serverTimestamp(),seedCount:seed.length});
console.log('Healthcare V1 migration completed. Existing listings and donor data unchanged.');

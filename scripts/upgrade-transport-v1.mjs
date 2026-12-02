import {readFile} from 'node:fs/promises';
import {applicationDefault,initializeApp} from 'firebase-admin/app';
import {getFirestore,FieldValue} from 'firebase-admin/firestore';
const rows=JSON.parse(await readFile(new URL('../data/transport-seed.json',import.meta.url),'utf8'));
const ids=new Set();
if(rows.length!==30||rows.filter(r=>r.fareMin!=null).length!==18)throw Error('Unexpected seed counts');
for(const r of rows){
 if(!/^[a-zA-Z0-9_-]{1,100}$/.test(r.id)||ids.has(r.id))throw Error('Invalid or duplicate record ID');ids.add(r.id);
 if(r.fareMin!=null&&(r.fareMin<=0||r.fareMax<r.fareMin||r.fareStatus!=='Pending Confirmation'||!r.fareSource.startsWith('User-provided')))throw Error('Invalid fare '+r.id);
 if(r.fareMin==null&&(r.fareMax!=null||r.fareStatus!=='Unknown'))throw Error('Invalid missing fare');
 if(r.phone&&(!['Cross-Checked','Verified'].includes(r.phoneStatus)||!r.sourceUrl.startsWith('https://')||!r.extraSourceUrl.startsWith('https://')||r.sourceUrl===r.extraSourceUrl))throw Error('Contact lacks corroboration');
}
console.log('30 transport records validated; 18 exact local fares, 5 unknown-fare routes, 7 operator records.');
if(process.argv.includes('--validate-only'))process.exit(0);
initializeApp({credential:applicationDefault(),projectId:'smart-mirsarai'});
const db=getFirestore(),col=db.collection('transportDirectory'),marker=db.collection('transportConfig').doc('v1');
if((await marker.get()).exists){console.log('Already initialized. No writes.');process.exit(0);}
const existing=await col.get(),seen=new Set(existing.docs.map(d=>d.id)),queue=rows.filter(r=>!seen.has(r.id));
console.log('Plan: '+queue.length+' create-only records; '+seen.size+' existing documents retained.');
if(!process.argv.includes('--apply')){console.log('Dry run only.');process.exit(0);}
for(const r of queue){
 const {id,...data}=r,ref=col.doc(id),audit=ref.collection('audit').doc('migration-v1');
 await db.runTransaction(async tx=>{const current=await tx.get(ref);if(current.exists)return;tx.create(ref,{...data,updatedAt:FieldValue.serverTimestamp(),auditId:audit.id});tx.create(audit,{action:'import',actor:'server-migration-v1',before:{},after:data,at:FieldValue.serverTimestamp()});});
}
await db.runTransaction(async tx=>{const m=await tx.get(marker);if(!m.exists)tx.create(marker,{version:1,completedAt:FieldValue.serverTimestamp(),seedCount:rows.length});});
console.log('Transport V1 migration completed. Other collections unchanged.');

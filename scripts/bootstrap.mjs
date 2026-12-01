// Run only from a trusted machine with Google Application Default Credentials.
// No service account key is needed or stored.
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { readFile } from 'node:fs/promises';
const projectId='smart-mirsarai';
const args=process.argv.slice(2);
if(!args.includes('--apply')){
  console.log('Dry run: pass --apply and optionally --admin-uid UID to initialize the verified starter directory in '+projectId+'.');
}
const rows=JSON.parse(await readFile(new URL('../data/mirsarai-seed.json',import.meta.url),'utf8'));
const categories=new Set(['Jobs','Economic zone','Healthcare','Emergency','Blood donation','Education','Agriculture','Contacts','Public services','Tourism']);
const ids=new Set();
for(const r of rows){
  if(typeof r.id!=='string'||!r.id.match(/^[a-z0-9-]+$/)||ids.has(r.id)||!categories.has(r.category)||typeof r.published!=='boolean')throw Error('Invalid or duplicate record: '+r.id);
  ids.add(r.id);
  for(const k of ['titleBn','titleEn','descriptionBn','descriptionEn','sourceUrl','checkedOn'])if(typeof r[k]!=='string'||!r[k].trim())throw Error('Missing '+k+' on '+r.id);
  if(!r.sourceUrl.startsWith('https://')||r.titleBn.length>200)throw Error('Invalid source or title: '+r.id);
  if(r.category==='Jobs'&&(!r.expiresAt||!Number.isFinite(Date.parse(r.expiresAt))))throw Error('Job deadline required: '+r.id);
  if(r.expiresAt!==null&&!Number.isFinite(Date.parse(r.expiresAt)))throw Error('Invalid expiry: '+r.id);
}
if(rows.length>400)throw Error('Starter directory exceeds single transaction size');
console.log('Validated '+rows.length+' records; '+rows.filter(r=>r.published).length+' publication candidates.');
if(!args.includes('--apply'))process.exit(0);
const app=initializeApp({credential:applicationDefault(),projectId});
const db=getFirestore(app);
const uidIndex=args.indexOf('--admin-uid');
if(uidIndex!==-1){
  const uid=args[uidIndex+1];
  if(!uid||uid.startsWith('--'))throw Error('Existing Auth user UID required.');
  const auth=getAuth(app);
  const user=await auth.getUser(uid);
  await auth.setCustomUserClaims(uid,{...user.customClaims,admin:true});
  console.log('Administrator claim set for the specified existing Auth user.');
}
const status=db.collection('directoryConfig').doc('status');
await db.runTransaction(async tx=>{
  const meta=await tx.get(status);
  if(meta.data()?.initialized===true){console.log('Already initialized; no records changed.');return;}
  const refs=rows.map(r=>db.collection('listings').doc(r.id));
  const existing=await tx.getAll(...refs);
  rows.forEach((r,i)=>{
    if(existing[i].exists)return;
    const {id,expiresAt,...data}=r;
    const deadline=expiresAt?new Date(expiresAt):null;
    const published=r.published&&(!deadline||deadline.getTime()>Date.now());
    tx.set(refs[i],{...data,published,expiresAt:deadline?Timestamp.fromDate(deadline):null,updatedAt:FieldValue.serverTimestamp()});
  });
  tx.set(status,{initialized:true,updatedAt:FieldValue.serverTimestamp()});
});
console.log('Directory initialization transaction completed.');

import test,{before,after} from 'node:test';
import {readFile} from 'node:fs/promises';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {doc,getDoc,setDoc,updateDoc,writeBatch,serverTimestamp,Timestamp} from 'firebase/firestore';
let env;
const facility='fixture-doctor',provider='fixture-clinic';
const base={category:'Healthcare',kind:'doctor',titleBn:'পরীক্ষা',titleEn:'Test fixture',descriptionBn:'পরীক্ষা',descriptionEn:'Test fixture',sourceUrl:'https://example.invalid/',checkedOn:'2026-12-02',verification:'Verified',published:true,appointmentEnabled:true,appointmentProviderId:provider,schedule:'Fixture only'};
before(async()=>{
 env=await initializeTestEnvironment({projectId:'demo-smart-mirsarai',firestore:{rules:await readFile(new URL('../../firestore.rules',import.meta.url),'utf8')}});
 await env.clearFirestore();
 await env.withSecurityRulesDisabled(async c=>{
  const db=c.firestore();
  await setDoc(doc(db,'healthDirectory',facility),base);
  await setDoc(doc(db,'healthDirectory','draft'),{...base,published:false,verification:'Pending',appointmentEnabled:false});
 });
});
after(async()=>{if(env)await env.cleanup();});
const client=(uid,claims={})=>env.authenticatedContext(uid,claims).firestore();
test('public can see published facilities, not drafts; no public writes',async()=>{
 const db=env.unauthenticatedContext().firestore();
 await assertSucceeds(getDoc(doc(db,'healthDirectory',facility)));
 await assertFails(getDoc(doc(db,'healthDirectory','draft')));
 await assertFails(updateDoc(doc(db,'healthDirectory',facility),{titleEn:'tampered'}));
});
test('admin edit requires paired audit; partnership cannot be enabled by ordinary admin',async()=>{
 const db=client('admin',{admin:true,email_verified:true});
 const ref=doc(db,'healthDirectory','new-record');
 const data={...base,kind:'clinic',appointmentEnabled:false,appointmentProviderId:'',updatedAt:serverTimestamp(),auditId:'a'};
 await assertFails(setDoc(ref,data));
 const batch=writeBatch(db);batch.set(ref,data);batch.set(doc(ref,'audit','a'),{action:'create',actor:'admin',before:{},after:{},at:serverTimestamp()});
 await assertSucceeds(batch.commit());
 const bad=writeBatch(db);bad.update(ref,{appointmentEnabled:true,appointmentProviderId:provider,updatedAt:serverTimestamp(),auditId:'b'});bad.set(doc(ref,'audit','b'),{action:'edit',actor:'admin',before:{},after:{},at:serverTimestamp()});
 await assertFails(bad.commit());
 await assertFails(updateDoc(doc(ref,'audit','a'),{actor:'other'}));
});
test('correction report only for published record and fixed reason',async()=>{
 const db=client('reporter',{email_verified:true});
 const r=doc(db,'healthReports','reporter_'+facility);
 const data={uid:'reporter',facilityId:facility,reason:'Incorrect address',status:'pending',createdAt:serverTimestamp()};
 await assertSucceeds(setDoc(r,data));
 await assertFails(updateDoc(r,{status:'reviewed'}));
 await assertFails(getDoc(doc(client('other',{email_verified:true}),'healthReports','reporter_'+facility)));
 const admin=client('admin',{admin:true,email_verified:true});
 await assertSucceeds(updateDoc(doc(admin,'healthReports','reporter_'+facility),{status:'reviewed',reviewedAt:serverTimestamp()}));
});
test('appointment is private and only participating institution approves',async()=>{
 const owner=client('requester',{email_verified:true});
 const id='test-request',r=doc(owner,'healthAppointments',id);
 const data={uid:'requester',doctorId:facility,providerId:provider,requesterName:'Test requester',phone:'01000000000',preferredDate:Timestamp.fromMillis(Date.now()+86400000),adultOrGuardian:true,consent:true,status:'requested',createdAt:serverTimestamp(),updatedAt:serverTimestamp()};
 await assertFails(setDoc(doc(owner,'healthAppointments','bad'),{...data,doctorId:'draft'}));
 await assertSucceeds(setDoc(r,data));
 await assertFails(updateDoc(r,{status:'approved',updatedAt:serverTimestamp()}));
 await assertFails(getDoc(doc(client('admin',{admin:true,email_verified:true}),'healthAppointments',id)));
 await assertFails(getDoc(doc(client('other',{healthFacility:'another',email_verified:true}),'healthAppointments',id)));
 const operator=client('operator',{healthFacility:provider,email_verified:true});
 await assertSucceeds(getDoc(doc(operator,'healthAppointments',id)));
 await assertSucceeds(updateDoc(doc(operator,'healthAppointments',id),{status:'approved',updatedAt:serverTimestamp()}));
 await assertSucceeds(updateDoc(r,{status:'cancelled',updatedAt:serverTimestamp()}));
 await assertSucceeds(getDoc(r));
});

import test,{before,after} from 'node:test';
import {readFile} from 'node:fs/promises';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';
import {doc,getDoc,setDoc,updateDoc,writeBatch,serverTimestamp} from 'firebase/firestore';
let env;
const base={recordType:'route',mode:'local_bus',titleBn:'পরীক্ষা',titleEn:'Fixture only',fromBn:'ক',fromEn:'A',toBn:'খ',toEn:'B',sourceType:'User-provided',checkedOn:'2026-12-02',sourceUrl:'',extraSourceUrl:'',verification:'Pending Confirmation',fareMin:15,fareMax:15,fareStatus:'Pending Confirmation',fareSource:'Test only',fareDate:'2026-12-02',phone:'',phoneStatus:'Unknown',published:true,active:true};
before(async()=>{
 env=await initializeTestEnvironment({projectId:'demo-smart-mirsarai-transport',firestore:{rules:await readFile(new URL('../../firestore.rules',import.meta.url),'utf8')}});
 await env.clearFirestore();
 await env.withSecurityRulesDisabled(async c=>{const db=c.firestore();await setDoc(doc(db,'transportDirectory','public'),base);await setDoc(doc(db,'transportDirectory','draft'),{...base,published:false});await setDoc(doc(db,'transportDirectory','closed'),{...base,active:false});});
});
after(async()=>{if(env)await env.cleanup();});
const client=(uid,claims={})=>env.authenticatedContext(uid,claims).firestore();
function paired(db,id,row){const ref=doc(db,'transportDirectory',id),batch=writeBatch(db);batch.set(ref,{...row,auditId:'a',updatedAt:serverTimestamp()});batch.set(doc(ref,'audit','a'),{action:'create',actor:'admin',before:{},after:row,at:serverTimestamp()});return batch.commit();}
test('public sees active published routes only and cannot edit',async()=>{
 const db=env.unauthenticatedContext().firestore();await assertSucceeds(getDoc(doc(db,'transportDirectory','public')));await assertFails(getDoc(doc(db,'transportDirectory','draft')));await assertFails(getDoc(doc(db,'transportDirectory','closed')));await assertFails(updateDoc(doc(db,'transportDirectory','public'),{fareMin:1}));
});
test('admin writes require audit and do not allow invalid fare or unsupported verification',async()=>{
 const db=client('admin',{admin:true,email_verified:true});
 await assertFails(setDoc(doc(db,'transportDirectory','no-audit'),{...base,updatedAt:serverTimestamp(),auditId:'a'}));
 await assertSucceeds(paired(db,'valid',base));
 await assertFails(paired(db,'negative',{...base,fareMin:-1}));
 await assertFails(paired(db,'fake-verified',{...base,fareStatus:'Verified'}));
 await assertFails(paired(db,'unknown-price',{...base,fareStatus:'Unknown'}));
 await assertFails(paired(db,'private-phone',{...base,phone:'01000000000',phoneStatus:'Unverified'}));
 await assertFails(updateDoc(doc(db,'transportDirectory','valid','audit','a'),{actor:'other'}));
});
test('only verified users submit enum correction; admin alone resolves',async()=>{
 const db=client('reporter',{email_verified:true}),r=doc(db,'transportReports','reporter_public');
 await assertSucceeds(setDoc(r,{uid:'reporter',recordId:'public',reason:'Incorrect fare',status:'pending',createdAt:serverTimestamp()}));
 await assertFails(updateDoc(r,{status:'reviewed'}));
 await assertFails(getDoc(doc(client('other',{email_verified:true}),'transportReports','reporter_public')));
 await assertSucceeds(updateDoc(doc(client('admin',{admin:true,email_verified:true}),'transportReports','reporter_public'),{status:'reviewed',reviewedAt:serverTimestamp()}));
});

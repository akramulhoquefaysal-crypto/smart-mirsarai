import {initializeApp} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {getMessaging} from 'firebase-admin/messaging';
import {onSchedule} from 'firebase-functions/v2/scheduler';
import {forecastURL,validateForecast,forecastAlerts,quakeAlerts,officialAlertValid,overlap,QUAKE,bdTime} from './logic.mjs';

initializeApp();
const db=getFirestore(),nowSec=()=>Math.floor(Date.now()/1000);
const alerts=db.collection('weatherAlerts'),state=db.collection('weatherPrivate');
async function fetchJson(url){
 const response=await fetch(url,{signal:AbortSignal.timeout(20000),headers:{'Accept':'application/json','User-Agent':'SmartMirsaraiWeather/1.6'}});
 if(!response.ok)throw Error('HTTP '+response.status);
 const bytes=await response.arrayBuffer();if(bytes.byteLength>5000000)throw Error('Response too large');
 return JSON.parse(new TextDecoder().decode(bytes));
}
function publicAlert(a){const {topic,...publicFields}=a;return {...publicFields,...(a.category==='rain'?{rainPreset:topic.slice(5)}:{})};}
// At-most-once submission to FCM: reserve transactionally before sending.
// A crash or ambiguous timeout may lose delivery, but never retry blindly.
async function claimEvent(a,id){
 const ref=state.doc('send-'+id);
 return db.runTransaction(async tx=>{const old=await tx.get(ref);if(old.exists)return false;tx.create(ref,{claimed:nowSec(),expires:a.expires,category:a.category});return true;});
}
async function push(a,id){
 if(a.expires<=nowSec())return;
 if(!await claimEvent(a,id))return;
 try{
  const ttl=Math.max(0,Math.min(3600,a.expires-nowSec()))*1000;
  const messageId=await getMessaging().send({topic:'weather_mirsarai_'+a.topic,notification:{title:a.titleBn,body:a.bodyBn},data:{type:'weather',alertId:id,category:a.category,severity:a.severity},android:{priority:'high',ttl,collapseKey:'wx_'+a.topic,notification:{tag:'wx_'+a.topic}}});
  await state.doc('send-'+id).set({status:'acceptedByFCM',messageId},{merge:true});
 }catch(e){await state.doc('send-'+id).set({status:'failedOrUnknown',errorCode:String(e?.code??'unknown').slice(0,100)},{merge:true});console.error('FCM not confirmed',a.category);}
}
async function processForecast(now){
 const data=await fetchJson(forecastURL(process.env.OPEN_METEO_API_KEY??''));
 if(!validateForecast(data,now))throw Error('Incomplete or stale forecast');
 await db.collection('weatherPublic').doc('forecast').set({fetched:now,data});
 const candidates=forecastAlerts(data,now);
 const topics=['rain_standard','rain_early','rain_high','heavy','thunder','lightning','wind'];
 for(const topic of topics){
  const a=candidates.find(v=>v.topic===topic),ref=state.doc('episode-'+topic);
  const outcome=await db.runTransaction(async tx=>{
   const snap=await tx.get(ref),old=snap.data();
   if(!a){
    if(old?.id&&old.active){tx.set(alerts.doc(old.id),{active:false,updated:now},{merge:true});tx.set(ref,{active:false},{merge:true});}
    return null;
   }
   // Overlapping/adjacent intervals reuse event identity even after a forecast revision.
   const reuse=old?.id&&overlap(old,a)&&old.end>now;
   const id=reuse?old.id:'forecast-'+topic+'-'+a.start;
   if(old?.id&&old.id!==id&&old.active)tx.set(alerts.doc(old.id),{active:false,updated:now},{merge:true});
   tx.set(alerts.doc(id),{...publicAlert(a),published:reuse?old.published:now,updated:now});
   tx.set(ref,{id,start:a.start,end:a.end,published:reuse?old.published:now,active:true});
   return {id,a};
  });
  if(outcome)await push(outcome.a,outcome.id);
 }
 const bd=new Date((now+21600)*1000);
 if(bd.getUTCHours()===7&&bd.getUTCMinutes()<15){
  const day=bd.toISOString().slice(0,10),id='general-'+day;
  const a={category:'general',topic:'general',severity:'information',active:true,published:now,expires:now+3600,area:'Mirsarai',source:'Open-Meteo model forecast',url:'https://open-meteo.com/',titleBn:'সকালের আবহাওয়া',titleEn:'Morning weather',bodyBn:'মীরসরাই: মডেলভিত্তিক বর্তমান তাপমাত্রা '+data.current.temperature_2m+'°C। '+bdTime(now),bodyEn:'Mirsarai model-estimated temperature '+data.current.temperature_2m+'°C. '+bdTime(now)};
  await alerts.doc(id).set(publicAlert(a));await push(a,id);
 }
}
async function processQuakes(now){
 for(const a of quakeAlerts(await fetchJson(QUAKE),now)){const old=await alerts.doc(a.id).get();await alerts.doc(a.id).set({...publicAlert(a),published:old.data()?.published??a.published,updated:now});await push(a,a.id);}
}
async function processOfficial(now){
 const snapshot=await db.collection('officialWeatherReviewed').where('active','==',true).limit(100).get();
 for(const doc of snapshot.docs){const a=doc.data();if(!officialAlertValid(a,now))continue;
  const id='official-'+doc.id;const event={...a,topic:a.category};
  const {verified,...pub}=publicAlert(event);await alerts.doc(id).set(pub);await push(event,id);
 }
 // Retracted/expired manually reviewed records are removed from active public history.
 const live=await alerts.where('active','==',true).limit(200).get();
 for(const doc of live.docs){const a=doc.data();if(a.expires<=now){await doc.ref.update({active:false,updated:now});continue;}
  if(doc.id.startsWith('official-')){const official=await db.collection('officialWeatherReviewed').doc(doc.id.slice(9)).get();if(!officialAlertValid(official.data(),now))await doc.ref.update({active:false,updated:now});}
 }
}
export const monitorMirsaraiWeather=onSchedule({schedule:'every 15 minutes',timeZone:'Asia/Dhaka',region:'asia-south1',timeoutSeconds:180,maxInstances:1,concurrency:1},async()=>{
 const now=nowSec();
 const results=await Promise.allSettled([processForecast(now),processQuakes(now),processOfficial(now)]);
 for(let i=0;i<results.length;i++){const r=results[i];await state.doc('monitor-'+i).set({checked:now,ok:r.status==='fulfilled'},{merge:true});if(r.status==='rejected')console.error('Monitor failed',i,String(r.reason?.message??'unknown').slice(0,150));}
});

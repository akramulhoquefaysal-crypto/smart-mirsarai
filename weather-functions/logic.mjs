export const LAT=22.7722,LON=91.575;
export const SOURCE='https://open-meteo.com/';
export const QUAKE='https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/2.5_day.geojson';
export const presets={standard:{prob:50,mm:0.1,window:60},early:{prob:50,mm:0.1,window:120},high:{prob:70,mm:1,window:60}};
export const current='temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,cloud_cover,surface_pressure,wind_speed_10m,wind_direction_10m,is_day';
export const hourly='temperature_2m,precipitation_probability,precipitation,weather_code,wind_speed_10m,wind_gusts_10m,uv_index';
export const daily='temperature_2m_max,temperature_2m_min,weather_code,precipitation_probability_max,precipitation_sum,wind_speed_10m_max,wind_direction_10m_dominant,sunrise,sunset,uv_index_max';
export function forecastURL(key=''){
 const url=new URL(key?'https://customer-api.open-meteo.com/v1/forecast':'https://api.open-meteo.com/v1/forecast');
 for(const [k,v] of Object.entries({latitude:LAT,longitude:LON,current,hourly,daily,forecast_days:7,timezone:'Asia/Dhaka',timeformat:'unixtime',wind_speed_unit:'kmh',precipitation_unit:'mm'}))url.searchParams.set(k,String(v));
 if(key)url.searchParams.set('apikey',key);return url;
}
const finite=v=>typeof v==='number'&&Number.isFinite(v);
export function validateForecast(data,now){
 const h=data?.hourly,d=data?.daily,c=data?.current;
 if(!h||!d||!c||!finite(c.time)||!finite(c.temperature_2m)||Math.abs(c.time-now)>10800)return false;
 if(!Array.isArray(h.time)||!Array.isArray(d.time)||d.time.length<7||h.time.filter(t=>finite(t)&&t>now).length<24)return false;
 for(const [group,fields] of [[h,hourly],[d,daily]]){if(!group.time.every(finite))return false;for(const k of fields.split(','))if(!Array.isArray(group[k])||group[k].length!==group.time.length)return false;}
 return h.time.every((v,i)=>i===0||v-h.time[i-1]===3600);
}
export function bdTime(t){return new Date((t+21600)*1000).toISOString().slice(0,16).replace('T',' ')+' BST';}
// Open-Meteo hourly precipitation is for the PRECEDING hour. Only a wholly
// future interval qualifies as advance warning; current intervals are not future.
export function forecastAlerts(data,now){
 if(!validateForecast(data,now))return [];
 const h=data.hourly,rows=h.time.map((end,i)=>({start:end-3600,end,prob:h.precipitation_probability[i],mm:h.precipitation[i],code:h.weather_code[i],gust:h.wind_gusts_10m[i]}));
 const alerts=[];
 function add(category,topic,window,predicate,titleBn,titleEn,detail){
  const hits=rows.filter(r=>r.start>=now&&r.start<=now+window*60&&predicate(r));
  if(!hits.length)return;
  const first=hits[0];let end=first.end;
  // Extend event over contiguous qualifying intervals, including beyond warning window.
  for(const r of rows){if(r.start===end&&predicate(r))end=r.end;}
  const period=bdTime(first.start)+' – '+bdTime(end);
  const extra=detail(first);
  alerts.push({category,topic,start:first.start,end,expires:end,severity:'advisory',titleBn,titleEn,
   bodyBn:'মীরসরাই: '+period+'। '+extra.bn+'। এটি মডেলভিত্তিক সম্ভাবনা, নির্ভুল শুরুর সময় বা সরকারি সতর্কতা নয়।',
   bodyEn:'Mirsarai: '+period+'. '+extra.en+'. Model-based estimate, not an exact onset or official warning.',
   source:'Open-Meteo model forecast',url:SOURCE,area:'Mirsarai',published:now,active:true});
 }
 const rainDetail=r=>({bn:'বৃষ্টির সম্ভাবনা '+r.prob+'%, প্রথম ঘণ্টায় সম্ভাব্য '+r.mm+' mm',en:'Rain probability '+r.prob+'%, first-hour expected '+r.mm+' mm'});
 for(const [preset,p] of Object.entries(presets))add('rain','rain_'+preset,p.window,r=>finite(r.prob)&&finite(r.mm)&&r.prob>=p.prob&&r.mm>=p.mm,'বৃষ্টির পূর্বাভাস','Rain forecast',rainDetail);
 add('heavy','heavy',120,r=>finite(r.mm)&&r.mm>=10&&finite(r.prob)&&r.prob>=50,'ভারী বৃষ্টির মডেল পূর্বাভাস','Heavy rain model advisory',rainDetail);
 add('thunder','thunder',120,r=>[95,96,99].includes(r.code),'বজ্রঝড়ের পূর্বাভাস','Thunderstorm forecast',()=>({bn:'বজ্রসহ বৃষ্টির সম্ভাবনা। নিরাপদ ভবনের ভেতরে থাকুন',en:'Thunderstorms possible. Stay inside a safe building'}));
 add('lightning','lightning',120,r=>[95,96,99].includes(r.code),'বজ্রপাতের ঝুঁকির পূর্বাভাস','Lightning risk forecast',()=>({bn:'বজ্রঝড়ের মডেল পূর্বাভাস থেকে ঝুঁকি অনুমান। বজ্রপাতের স্থান বা সময় শনাক্ত করা হয়নি',en:'Risk inferred from a thunderstorm forecast, not detected lightning or exact strike timing'}));
 add('wind','wind',120,r=>finite(r.gust)&&r.gust>=60,'দমকা বাতাসের পূর্বাভাস','Strong wind model advisory',r=>({bn:'দমকা বাতাসের পূর্বাভাস '+r.gust+' km/h',en:'Forecast gusts '+r.gust+' km/h'}));
 return alerts;
}
export function overlap(a,b){return a.start<=b.end&&b.start<=a.end;}
export function distance(lat,lon){const r=Math.PI/180,a=Math.sin((lat-LAT)*r/2)**2+Math.cos(lat*r)*Math.cos(LAT*r)*Math.sin((lon-LON)*r/2)**2;return 6371*2*Math.asin(Math.sqrt(Math.max(0,Math.min(1,a))));}
export function quakeAlerts(feed,now){
 if(!Array.isArray(feed?.features)||!finite(feed?.metadata?.generated)||Math.abs(feed.metadata.generated/1000-now)>3600)throw Error('Invalid/stale USGS feed');
 const found=[];
 for(const f of feed.features){
  const p=f?.properties,g=f?.geometry?.coordinates;
  if(!Array.isArray(g)||g.length<3||!g.every(finite)||!finite(p?.mag)||p.mag<4||!finite(p.time)||!finite(p.updated)||!['automatic','reviewed'].includes(p.status)||typeof f.id!=='string'||!/^[a-zA-Z0-9_-]{1,100}$/.test(f.id))continue;
  const occurred=Math.floor(p.time/1000);
  if(occurred>now||now-occurred>7200||Math.abs(g[0])>180||Math.abs(g[1])>90)continue;
  const km=distance(g[1],g[0]);if(km>250)continue;
  let url;try{url=new URL(p.url);if(url.protocol!=='https:'||url.hostname!=='earthquake.usgs.gov')continue;}catch{continue;}
  found.push({id:'usgs-'+f.id,category:'quake',topic:'quake',start:occurred,end:occurred+7200,expires:occurred+7200,published:now,active:true,severity:'information',area:'Within 250 km of Mirsarai',source:'USGS ('+p.status+')',url:url.href,titleBn:'ভূমিকম্পের ঘটনা শনাক্ত হয়েছে',titleEn:'Earthquake event reported',bodyBn:'USGS: M'+p.mag+', '+Math.round(km)+' কিমি দূরে। ঘটনার সময় '+bdTime(occurred)+'। এটি ঘটনার পরের তথ্য, আগাম সতর্কতা নয়। কম্পন হলে নিচু হন, ঢেকে রাখুন ও ধরে থাকুন।',bodyEn:'USGS: M'+p.mag+', '+Math.round(km)+' km away. Occurred '+bdTime(occurred)+'. Post-event report, not prediction. If shaking: drop, cover, hold on.'});
 }
 return found;
}
export function officialAlertValid(a,now){
 if(!a||a.verified!==true||a.active!==true||!['cyclone','flood','disaster'].includes(a.category)||!['advisory','severe','critical'].includes(a.severity)||!finite(a.published)||!finite(a.expires)||a.published>now||a.expires<=now||a.expires-a.published>7*86400)return false;
 if(!['titleBn','titleEn','bodyBn','bodyEn','area','source','classification','url'].every(k=>typeof a[k]==='string'&&a[k].trim().length>0&&a[k].length<=2000))return false;
 try{const u=new URL(a.url);return u.protocol==='https:'&&!u.username&&!u.password&&['bmd.gov.bd','www.bmd.gov.bd','ffwc.gov.bd','www.ffwc.gov.bd','aware.ddm.gov.bd','ddm.gov.bd','www.ddm.gov.bd'].includes(u.hostname);}catch{return false;}
}

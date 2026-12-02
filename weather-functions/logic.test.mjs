import test from 'node:test';
import assert from 'node:assert/strict';
import {forecastAlerts,validateForecast,forecastURL,quakeAlerts,officialAlertValid,overlap,hourly,daily} from './logic.mjs';
const now=1800000000;
function sample(){
 const times=Array.from({length:168},(_,i)=>now+3600*(i-2));
 const h={time:times},d={time:Array.from({length:7},(_,i)=>now+i*86400)};
 for(const k of hourly.split(','))h[k]=times.map(()=>0);
 for(const k of daily.split(','))d[k]=d.time.map(()=>0);
 return {current:{time:now,temperature_2m:25},hourly:h,daily:d};
}
test('valid forecast; reject malformed and stale',()=>{const x=sample();assert.ok(validateForecast(x,now));assert.ok(!validateForecast(x,now+20000));x.hourly.temperature_2m=[];assert.ok(!validateForecast(x,now));});
test('rain uses preceding interval, presets and event end',()=>{const x=sample(),h=x.hourly;h.precipitation_probability[4]=65;h.precipitation[4]=0.5;h.precipitation_probability[5]=65;h.precipitation[5]=0.5;const a=forecastAlerts(x,now);assert.ok(a.some(v=>v.topic==='rain_standard'&&v.start===now+3600&&v.end===now+10800));assert.ok(a.some(v=>v.topic==='rain_early'));assert.ok(!a.some(v=>v.topic==='rain_high'));});
test('missing values or an interval already underway cannot trigger rain',()=>{const x=sample();x.hourly.precipitation_probability[3]=90;x.hourly.precipitation[3]=10;x.hourly.precipitation_probability[4]=null;x.hourly.precipitation[4]=12;assert.ok(!forecastAlerts(x,now+1).some(v=>v.category==='rain'));});
test('thunder and lightning are model advisories only',()=>{const x=sample();x.hourly.weather_code[4]=95;const a=forecastAlerts(x,now);assert.equal(a.filter(v=>['thunder','lightning'].includes(v.category)).length,2);assert.ok(a.every(v=>v.severity==='advisory'));});
test('overlap deduplication',()=>{assert.ok(overlap({start:1,end:5},{start:4,end:8}));assert.ok(!overlap({start:1,end:5},{start:6,end:8}));});
test('USGS recent detected event only; stale feed rejected',()=>{const f={metadata:{generated:now*1000},features:[{id:'test',geometry:{coordinates:[91.575,22.7722,10]},properties:{mag:4.4,time:(now-60)*1000,updated:now*1000,status:'reviewed',url:'https://earthquake.usgs.gov/earthquakes/eventpage/test'}}]};assert.equal(quakeAlerts(f,now).length,1);f.features[0].properties.time=(now+60)*1000;assert.equal(quakeAlerts(f,now).length,0);assert.throws(()=>quakeAlerts(f,now+4000));});
test('official source validation and expiry',()=>{const a={verified:true,active:true,category:'cyclone',severity:'severe',published:now-1,expires:now+3600,titleBn:'পরীক্ষা',titleEn:'test',bodyBn:'পরীক্ষা',bodyEn:'test',area:'test',source:'BMD',classification:'source severity',url:'https://www.bmd.gov.bd/web/en/warning'};assert.ok(officialAlertValid(a,now));assert.ok(!officialAlertValid({...a,verified:false},now));assert.ok(!officialAlertValid({...a,url:'https://bmd.gov.bd.example.com/'},now));assert.ok(!officialAlertValid(a,now+4000));});
test('forecast source and no default key',()=>{assert.equal(forecastURL().hostname,'api.open-meteo.com');assert.equal(forecastURL().searchParams.get('timezone'),'Asia/Dhaka');assert.equal(forecastURL().searchParams.has('apikey'),false);});

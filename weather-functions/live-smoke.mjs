import {forecastURL,validateForecast,quakeAlerts,QUAKE} from './logic.mjs';
const now=Math.floor(Date.now()/1000);
let failed=false;
async function check(label,url,validate){
 try{const response=await fetch(url,{signal:AbortSignal.timeout(25000),headers:{'User-Agent':'SmartMirsarai/1.6 live contract test','Accept':'application/json'}});
 if(!response.ok)throw Error('HTTP '+response.status);
 const data=await response.json();validate(data);console.log(label+': live JSON contract passed');
 }catch(e){failed=true;console.error(label+': live contract failed: '+String(e.message));}
}
await check('Open-Meteo Mirsarai',forecastURL(),d=>{if(!validateForecast(d,now))throw Error('Invalid forecast contract');console.log('Hourly records: '+d.hourly.time.length+'; daily records: '+d.daily.time.length);});
await check('USGS detected-event feed',QUAKE,d=>{quakeAlerts(d,now);console.log('Feed records: '+d.features.length);});
if(failed)process.exitCode=1;

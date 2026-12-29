import { version } from '../protocol.mjs';
import assert from 'node:assert/strict';
import {createInterface} from 'node:readline';
import {spawn} from 'node:child_process';
import {setTimeout as delay} from 'node:timers/promises';
import {mkdtempSync} from 'node:fs';
import {tmpdir,freemem} from 'node:os';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';
const dir = mkdtempSync(join(tmpdir(),'outpost-smoke-'));
const project = fileURLToPath(new URL('../../',import.meta.url));
const [count=4,duration=22,capacity=10] = process.argv.slice(2).map(Number);
const external=process.env.OUTPOST_TEST_URL;
if(external && !/^http:\/\/127\.0\.0\.1:\d+$/.test(external)) throw Error('Loopback test URL required');
const base=external ? new URL(external).host : '127.0.0.1:17516';
const env={...process.env,MAX_ROOMS:String(Math.ceil(count/capacity)),TOPDOWNFLAG_DB:join(dir,'test.sqlite'),HOST:'127.0.0.1',PORT:'17516',OUTPOST_PORT:'19550',OUTPOST_TEST_CAPACITY:String(capacity)};
const spawnOptions={env,windowsHide:true,stdio:['ignore','pipe','pipe']};
const server=external?null:spawn(process.execPath,['server.mjs'],{...spawnOptions,cwd:join(project,'TopdownFlag-web')});
server?.stdout.pipe(process.stdout);
server?.stderr.pipe(process.stderr);
let scriptError=false;
const pooled=count>4 && !process.env.FULL_CLIENTS;
const seats=[],ended=new Set();
const users=[],clients=[],probes=new Set(),playing=new Set();
const pair = count===2 && !process.env.FULL_CLIENTS;
const rosters = new Map();
const post=async(op,token,name)=>{
 const res=await fetch('http://'+base+'/api/queue',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({op,token,name,build:version})});
 if(!res.ok)throw Error(await res.text());
 return res.status===204?null:res.json();
};
const keepalive=setInterval(()=>{
 for(const token of users.slice(pooled?seats.length:clients.length))post('poll',token).catch(()=>{});
},2000);
try{
 await delay(1000);
 for(let i=0;i<count;i++){
   if(capacity===2 && i>=4 && i%2===0){
     await delay(1000);
     if(freemem()<1200e6)throw Error('Low memory before room '+(i/2));
   }
   const entry = await post('join',undefined,pair?'Thắng UIT':undefined);
   users.push(entry.token);
   if(pair) assert.equal(entry.state,i===0?'waiting':'starting');
 }
 for(const [i,token] of users.entries()){
   let data;
   for(let n=0;n<160;n++){
     data=await post('poll',token);
     if(data.state==='ready')break;
     await delay(250);
   }
   if(!data.ticket)throw Error(data.state);
   if(pair) assert.equal(data.team,i);
   if(freemem()<1000e6)throw Error('Low memory');
   console.log('Seat',i,data.seat,data.room.slice(0,6));
   if(pooled){seats.push(data.ticket);continue;}
   const client=spawn(env.GODOT_BIN,['--headless','--path',project,'--log-file',join(dir,i+'.log'),'res://game/network/local_session.tscn'],{...spawnOptions,env:{...env,OUTPOST_ENDPOINT:'ws://'+base+'/arena/'+data.ticket,OUTPOST_TICKET:data.ticket,OUTPOST_PROBE:process.env.FULL_CLIENTS?'0':'1'}});
   client.stdout.on('data',data=>{
     if(/PROBE|WELCOME/.test(data))probes.add(i);
     if(/SAMPLE \d+ \d+ 1 /.test(data))playing.add(i);
     if(i===0)process.stdout.write(data);
   });
   if(pair) createInterface({input:client.stdout}).on('line',line=>{
     if(line.startsWith('ROSTER '))rosters.set(i,JSON.parse(line.slice(7)));
   });
   client.stderr.on('data',data=>{ if(/ERROR:/.test(data)) scriptError=true; process.stderr.write(data); });
   clients.push(client);
   await delay(100);
 }
 if(pooled){
   const client=spawn(env.GODOT_BIN,['--headless','--path',project,'--log-file',join(dir,'group.log'),'--script','res://tests/probe_clients.gd'],
    {...spawnOptions,env:{...env,PROBE_SEATS:seats.join(','),PROBE_BASE:'ws://'+base,OUTPOST_PROBE:'1'}});
   clients.push(client);
   createInterface({input:client.stdout}).on('line',line=>{
     const [kind,n]=line.split(' ');
     if(kind==='ACTIVE'){probes.add(n);playing.add(n);}
     if(kind==='ENDED') ended.add(n);
   });
   client.stderr.on('data',data=>{if(/ERROR:/.test(data)) scriptError=true; process.stderr.write(data);});
 }
 for (let sec=0;sec<duration;sec++) {
   await delay(1000);
   if(freemem()<900e6)throw Error('Low memory during probe');
   if(ended.size===count) break;
   if(sec>30 && clients.every(c=>c.exitCode!==null)) break;
 }
 console.log('Connected',probes.size,'Playing',playing.size,'Free MB',Math.round(freemem()/1e6));
 if(pair){
   assert.equal(rosters.size,2);
   assert.deepEqual(rosters.get(0),rosters.get(1));
   const names=rosters.get(0);
   assert.equal(names.length,10);
   assert.equal(new Set(names).size,10);
   assert.ok(names.includes('Thắng UIT') && names.includes('Thắng UIT-2'));
   console.log('PASS both clients see two named players and eight bots');
 }
 if(pooled) console.log('Completed',ended.size,'missing',seats.map((_,i)=>i).filter(i=>!playing.has(String(i))));
 if(scriptError || (pooled && process.env.REQUIRE_END && ended.size!==count) || probes.size!==count || (!process.env.FULL_CLIENTS&&playing.size!==count))process.exitCode=1;
}finally{
 clearInterval(keepalive);
 for(const token of users)await post('leave',token).catch(()=>{});
 for(const client of clients)client.kill();
 await delay(500);
 server?.kill();
}

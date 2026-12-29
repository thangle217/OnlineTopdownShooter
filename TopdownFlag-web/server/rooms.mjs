import { randomUUID } from 'node:crypto';
import { spawn } from 'node:child_process';
import { createInterface } from 'node:readline';
import { connect } from 'node:net';
import { existsSync, mkdtempSync, renameSync, writeFileSync, rm } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { currentUser } from './auth.mjs';
import { resultInbox } from './results.mjs';
import { accountName, matchName, version } from '../protocol.mjs';
import { fail } from './http.mjs';

const inbox = resultInbox();
const maxRooms = Math.max(1, Math.min(10, Number.parseInt(process.env.MAX_ROOMS,10) || 2));
const initialLoad = 135000;
const live = p => !p.expired && !p.room?.finished;
const publicRoom = r => !r.finished && !r.closing;
const isOffline = () => !engine || !existsSync(engine) || !existsSync(join(project,'project.godot')) ||
  !existsSync(join(project,'game/network/local_session.tscn')) || draining;
export function roomStatus() {
  return {online:!isOffline(),draining,build:version,waiting:queue.length,
    rooms:rooms.size,limit:maxRooms,players:[...sessions.values()].filter(p=>live(p)&&p.connected).length,
    pendingResults:inbox.pending().size};
}
const engine = process.env.GODOT_BIN;
const project = process.env.OUTPOST_PROJECT || fileURLToPath(new URL('../../',import.meta.url));
const capacity = Math.max(2,Math.min(10,Number.parseInt(process.env.OUTPOST_TEST_CAPACITY,10) || 10));
const ports = new Set();
const rooms = new Set();
const sessions = new Map();
const queue = [];
const tickets = new Map();
let draining = false;
const now = () => Date.now();
const wait = 25000;
const hold = 60000;
const team = i => Number(i >= 1 && i <= 5);
const occupied = room => room.seats.filter(Boolean);
const minimumPerTeam = 1;

function manifest(room) {
  if (room.closed) return;
  const data = {minimum:minimumPerTeam, seats:room.seats.map(p =>
    p ? {id:p.id, name:p.name, ticket:p.ticket} : {})};
  // Never expose a half-written roster. A transient Windows sharing violation can
  // be retried next tick. Rebuild from current seats, never from a stale JSON blob.
  try {
    writeFileSync(room.path+'.new',JSON.stringify(data),{mode:0o600});
    renameSync(room.path+'.new',room.path);
    room.writeFailures = 0;
  } catch(error) {
    room.writeFailures = (room.writeFailures || 0) + 1;
    if (room.writeFailures===1) console.error('roster write',room.id,error.syscall,error.code);
    if (room.writeFailures>=20) cleanup(room);
  }
}

function cleanup(room) {
  if (room.closed) return;
  room.closed = true;
  rooms.delete(room);
  for (const p of occupied(room)) {
    tickets.delete(p.ticket);
    sessions.delete(p.token);
  }
  room.child?.kill();
}

function startRoom(oldest) {
  let port = Number(process.env.OUTPOST_PORT || 19086);
  while (ports.has(port)) port++;
  const dir = mkdtempSync(join(tmpdir(),'outpost-'));
  ports.add(port);
  const room = {id:randomUUID(), port, oldest, dir, path:join(dir,'roster.json'), members:new Map(),
    seats:Array(10).fill(null), started:new Date().toISOString(), created:now()};
  rooms.add(room);
  manifest(room);
  const child = room.child = spawn(engine,['--headless','--path',project,'--log-file',join(dir,'room.log'),
    'res://game/network/local_session.tscn','--','--server','--port='+port],
    {windowsHide:true,stdio:['ignore','pipe','pipe'],env:{...process.env,OUTPOST_MANIFEST:room.path}});
  child.stderr.on('data',chunk=>console.error(port,String(chunk).slice(0,1000)));
  child.once('error',error=>{ console.error('room startup',room.id,error.code);cleanup(room); });
  child.once('close',()=>{
    cleanup(room);
    ports.delete(port);
    rm(dir,{recursive:true,force:true,maxRetries:3},err=>{
      if(err)console.error('room cleanup',room.id,err.code);
    });
  });
  createInterface({input:child.stdout}).on('line',line=>{
    if(room.closed) return;
    const [kind,key] = line.split(' ');
    const p = room.members.get(key);
    if(kind==='LISTEN') room.ready = true;
    if(kind==='CLOSING') room.closing = true;
    if(kind==='METRICS') room.lastTick=now();
    if(kind==='PLAYING') room.playing = true;
    if(kind==='CONNECTED' && p) {
      p.entered = p.connected = true;
      p.expires = Infinity;
    }
    if(kind==='DISCONNECTED' && p && p.connected) {
      p.connected = false;
      p.expires = now()+hold;
    }
    if (kind==='DEPART') {
      const [id,row] = JSON.parse(line.slice(7));
      if (room.members.has(id)) room.members.get(id).departed = row;
    }
    if(kind==='RESULT' && !room.finished) {
      room.finished = true;
      const result = JSON.parse(line.slice(7));
      // Results are immutable. Release admission now, keep the final frame available briefly.
      for(const player of occupied(room)) tickets.delete(player.ticket);
      inbox.record(room,result);
      setTimeout(()=>cleanup(room),5000).unref();
    }
    if(['LISTEN','PLAYING','METRICS','RESULT'].includes(kind)) console.log(port,kind,kind==='METRICS'?line.slice(8):'');
  });
  return room;
}

function assign(room,p) {
  const count = [0,0];
  for(const player of occupied(room)) count[player.team]++;
  p.team = Number(count[0]>count[1]);
  // Slot 0 and 1 are the first Hard bots. Replace Medium bots first.
  p.seat = [6,2,7,3,8,4,9,5,0,1].find(i=>!room.seats[i] && team(i)===p.team);
  const names = new Set(occupied(room).map(player=>player.name.toLowerCase()));
  const original = Array.from(p.name);
  for (let n=2; names.has(p.name.toLowerCase()); n++) {
    const suffix = '-' + n;
    p.name = original.slice(0,16-suffix.length).join('').trimEnd() + suffix;
  }
  room.seats[p.seat] = p;
  room.members.set(p.id,p);
  p.room = room;
  p.expires = now()+initialLoad;
  manifest(room);
}

function remove(p) {
  const idx = queue.indexOf(p);
  if(idx>=0) queue.splice(idx,1);
  tickets.delete(p.ticket);
  sessions.delete(p.token);
  const room = p.room;
  if(!room) return;
  room.seats[p.seat] = null;
  const survivors = occupied(room);
  if(survivors.length===0) cleanup(room);
  else {
    room.oldest = Math.min(...survivors.map(member=>member.since));
    manifest(room);
  }
}

function match() {
  for (const p of sessions.values()) if (p.expires <= now()) remove(p);
  for(const room of rooms) {
    if(!room.finished && now()-(room.lastTick||room.created)>(room.ready?60000:30000)) {
      console.error('room stalled',room.id);
      cleanup(room);
    }
    else if(room.writeFailures) manifest(room);
    else if (!room.playing && room.oldest+wait<=now() && new Set(occupied(room).map(p=>p.team)).size===1) {
      // All opponents left the countdown. Let the remaining players requeue.
      for(const p of occupied(room)) {
        tickets.delete(p.ticket);
        p.expired=true;
        p.expires=now()+30000;
        room.seats[p.seat]=null;
        p.room=null;
      }
      cleanup(room);
    }
  }
  if(draining) {
    for(const p of queue.splice(0)) { p.expired = true; p.reason = 'OFFLINE'; p.expires=now()+30000; }
    return;
  }
  while (queue.length) {
    const room = [...rooms].find(r=>publicRoom(r) && occupied(r).length < capacity);
    if(room) { assign(room,queue.shift()); continue; }
    const oldest = queue[0].since;
    if(queue.length<2*minimumPerTeam && now()-oldest<wait) break;
    if(queue.length===1) {
      const p = queue.shift();
      if([...rooms].filter(r=>!r.finished).length>=maxRooms) p.reason='FULL';
      p.expired = true;
      p.expires = now()+30000;
      break;
    }
    if([...rooms].filter(r=>!r.finished).length>=maxRooms) {
      if(now()-oldest<wait) break;
      const p=queue.shift();
      p.expired=true; p.reason='FULL'; p.expires=now()+30000;
      continue;
    }
    try { startRoom(oldest); }
    catch(error) {
      console.error('room creation',error.code);
      const p=queue.shift();
      p.expired=true; p.reason='OFFLINE'; p.expires=now()+30000;
    }
  }
}

function answer(p,res) {
  const data = {token:p.token, left:Math.max(0,Math.ceil((p.since+wait-now())/1000))};
  const room = p.room;
  if(p.reason) {
    remove(p);
    return fail(res,503,p.reason,p.reason==='FULL'?'Server full.':'Quick Play is offline.');
  }
  if(p.expired) return res.json({...data,state:'alone'});
  if(!room) {
    p.expires = now()+8000;
    return res.json({...data,state:'waiting',count:queue.length});
  }
  if(room.finished) return res.json({...data,state:'finished'});
  if(p.connected) return res.json({...data,state:'active'});
  if(!room.ready || room.writeFailures) return res.json({...data,state:'starting'});
  if(!tickets.has(p.ticket)) {
    if (p.upgraded && now()-p.upgraded<5000) return res.json({...data,state:'starting'});
    p.ticket = randomUUID();
    tickets.set(p.ticket,p);
    manifest(room);
    if(room.writeFailures) return res.json({...data,state:'starting'});
  }
  res.json({...data,state:'ready',ticket:p.ticket,seat:p.seat,team:p.team,room:room.id});
}

export function registerQueue(app) {
  app.post('/api/queue',(req,res)=>{
    const {op,token,build} = req.body || {};
    if(build!==version) return fail(res,409,'VERSION','Reload the page to update the game.');
    const user = currentUser(req);
    match();
    const existing = sessions.get(token);
    if(op!=='join') {
      if(!existing || existing.user !== user?.id) return fail(res,410,'EXPIRED','Session expired.');
      if(op==='leave') { remove(existing); return res.status(204).end(); }
      return answer(existing,res);
    }
    if(existing && existing.user === user?.id) return answer(existing,res);
    if(isOffline()) return fail(res,503,'OFFLINE','Quick Play is offline.');
    if(user && [...sessions.values()].some(p=>live(p)&&p.user===user.id)) return fail(res,409,'DUPLICATE','Already playing in another tab.');
    if([...sessions.values()].filter(live).length>=20) return fail(res,503,'FULL','Server full.');
    const chosen = matchName(req.body.name);
    if(req.body.name !== undefined && !chosen) return fail(res,400,'INVALID_NAME','Invalid player name.');
    const p = {token:randomUUID(),id:randomUUID(),since:now(),expires:now()+8000,
      user:user?.id,name:chosen || accountName(user?.displayName) || 'Ranger'+Math.floor(1000+Math.random()*9000)};
    sessions.set(p.token,p);
    queue.push(p);
    match();
    answer(p,res);
  });
  inbox.retry();
  setInterval(()=>inbox.retry(),10000).unref();
  setInterval(match,250).unref();
  process.on('SIGTERM',()=>{
    draining = true;
    match();
    inbox.retry();
    if (!rooms.size) process.exit();
    setInterval(()=>{ if(!rooms.size) process.exit(); },500).unref();
  });
  process.on('exit',()=>{for(const room of rooms) cleanup(room);});
}

// Only proxy one authorized WebSocket handshake to the selected loopback listener.
// Do not forward HTTP cookies, routing parameters or caller-supplied destinations.
export function attachSockets(server) {
  server.on('upgrade',(req,socket,head)=>{
    const ticket = /^\/arena\/([a-f0-9-]{36})$/.exec(req.url)?.[1];
    const p = tickets.get(ticket);
    const expected = process.env.TOPDOWNFLAG_ORIGIN || 'http://'+req.headers.host;
    if(!p || p.room.finished || p.expires<=now() || req.headers.upgrade?.toLowerCase()!=='websocket'
      || (req.headers.origin && req.headers.origin!==expected)) return socket.destroy();
    tickets.delete(ticket);
    p.upgraded = now();
    // Keep simultaneous browser upgrades from overflowing the room listener's pending queue.
    const at=Math.max(now(),p.room.nextUpgrade || 0);
    p.room.nextUpgrade=at+45;
    socket.once('error',()=>socket.destroy());
    socket.pause();
    setTimeout(()=>{
      if(socket.destroyed || p.room.closed || p.room.finished || !sessions.has(p.token)) return socket.destroy();
      proxyToRoom(p,req,socket,head);
    },Math.max(0,at-now()));
  });
}

function proxyToRoom(p,req,socket,head) {
    const upstream = connect(p.room.port,'127.0.0.1',()=>{
      const lines = ['GET / HTTP/1.1','Host: 127.0.0.1:'+p.room.port,'Connection: Upgrade','Upgrade: websocket'];
      for(const field of ['sec-websocket-key','sec-websocket-version','sec-websocket-protocol']){
        if(req.headers[field]) lines.push(field+': '+req.headers[field]);
      }
      upstream.write(lines.join('\r\n')+'\r\n\r\n');
      if(head.length) upstream.write(head);
      upstream.pipe(socket).pipe(upstream);
      socket.resume();
    });
    socket.on('error',()=>upstream.destroy()).on('close',()=>upstream.destroy());
    upstream.on('error',()=>socket.destroy()).on('close',()=>socket.destroy());
}

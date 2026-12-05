// Real Windows named-pipe transport; no ROM, Godot or launcher account needed.
const net=require('net'), cp=require('child_process'), assert=require('assert/strict');
const exe=process.argv[2];if(!exe)throw Error('Pass compiled AchievementChannelTest.exe');
const timeout=setTimeout(()=>{throw Error('Channel test timed out');},30000);
const name='RecompLauncher-test-'+process.pid;
let messages=[];
const server=net.createServer(socket=>{
 socket.on('error',()=>{});
 let buffer='';socket.setEncoding('utf8');
 socket.on('data',chunk=>{buffer+=chunk;let end;while((end=buffer.indexOf('\n'))>=0){
  const line=buffer.slice(0,end);buffer=buffer.slice(end+1);const data=JSON.parse(line);messages.push(data);
  if(data.t==='hello')socket.write('{"t":"list","achievements":[{"id":1,"event":"checkpoint_b"}]}\n{"t":"quiet"}\n');
 }});
});
server.listen('\\\\.\\pipe\\'+name,()=>{
 const child=cp.spawn(exe,[],{env:{...process.env,RL_SESSION:name}});
 child.stderr.pipe(process.stderr);
 child.on('error',e=>{throw e});
 child.on('exit',code=>{
  assert.equal(code,0);assert.equal(messages[0].t,'hello');assert.equal(messages[0].memory,false);assert.equal(messages[0].sdk,1);
  assert(messages.some(m=>m.t==='list_ok'&&m.rules===0&&m.boards===0&&!m.presence));
  const relevant=messages.filter(m=>['event','casual','save_loaded','lboard'].includes(m.t));
  assert.deepEqual(relevant.map(m=>m.t),['event','casual','save_loaded','lboard']);
  assert.equal(relevant[3].value,25000);
  assert.equal(cp.spawnSync(exe,['noop'],{env:{...process.env,RL_SESSION:''}}).status,0);
  assert.equal(cp.spawnSync(exe,['noop'],{env:{...process.env,RL_SESSION:'\\\\remote\\pipe\\RecompLauncher-test'}}).status,0);
  assert.equal(cp.spawnSync(exe,[],{env:{...process.env,RL_SESSION:'RecompLauncher-absent-'+process.pid},timeout:10000}).status,0);
  server.close();clearTimeout(timeout);console.log('PASS: hello, events-only list, ordered Casual/load/score, standalone no-op, remote-pipe rejection, unavailable launcher does not block.');
 });
});

// Optional private integration test. Import the player's own ROM into TEST_DATA first.
const net=require('net'),cp=require('child_process'),path=require('path'),assert=require('assert/strict');
const [exe,data]=process.argv.slice(2);if(!exe||!data)throw Error('Usage: node tests/game-achievements.cjs Moon-Patrol.exe TEST_DATA');
const session='RecompLauncher-game-test-'+process.pid,messages=[];
const timeout=setTimeout(()=>{throw Error('Exported game timed out');},15000);
const server=net.createServer(socket=>{
 socket.on('error',()=>{});socket.setEncoding('utf8');let buffer='';
 socket.on('data',chunk=>{buffer+=chunk;let end;while((end=buffer.indexOf('\n'))>=0){
  const message=JSON.parse(buffer.slice(0,end));buffer=buffer.slice(end+1);messages.push(message);
  if(message.t==='hello')socket.write('{"t":"list","achievements":[]}\n');
 }});
});
server.listen('\\\\.\\pipe\\'+session,()=>{
 const child=cp.spawn(path.resolve(exe),['--headless','--achievement-test'],{env:{...process.env,RL_SESSION:session,RECOMPLAUNCHER:'1',RECOMPLAUNCHER_DATA:path.resolve(data)}});
 let output='';child.stdout.on('data',b=>output+=b);child.stderr.on('data',b=>output+=b);
 child.on('error',e=>{throw e});
 child.on('exit',code=>{
  assert.equal(code,0,output);assert(output.includes('GAME ACHIEVEMENTS PASS'),output);
  assert(!/SCRIPT ERROR|GAME ACHIEVEMENTS FAIL/.test(output),output);
  assert.equal(messages[0].t,'hello');assert.equal(messages[0].version,'1.1.3');
  assert(messages.some(m=>m.t==='list_ok'));
  const firstEvent=messages.findIndex(m=>m.t==='event'),casual=messages.findIndex(m=>m.t==='casual');
  assert(casual>0&&casual<firstEvent,'Test launch must be Casual before awards');
  for(const name of ['score_10000','score_25000','first_aircraft','normal_f'])assert(messages.some(m=>m.t==='event'&&m.name===name),name);
  assert(messages.some(m=>m.t==='save_loaded'));
  assert.equal(messages.filter(m=>m.t==='lboard').length,1);
  const frames=messages.filter(m=>m.frame!==undefined).map(m=>m.frame);assert(frames.every((f,i)=>i===0||f>=frames[i-1]));
  clearTimeout(timeout);server.close();console.log('PASS: exported starter → native gameplay → named pipe, Casual before events, state load, monotonic frames and one score.');
 });
});

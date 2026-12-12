// Add the official save provider to Godot's binary XML without changing resources.
// Operates on a manifest extracted from the copied export template, never a user's APK.
const fs = require('fs');
const input = process.argv[2];
const raw = fs.readFileSync(input);
if (raw.readUInt16LE(0) !== 3 || raw.readUInt32LE(4) !== raw.length) throw Error('Invalid binary manifest');
const chunks = [];
for (let at = raw.readUInt16LE(2); at < raw.length;) {
  const size = raw.readUInt32LE(at + 4);
  if (size < 8 || at + size > raw.length) throw Error('Invalid XML chunk');
  chunks.push(Buffer.from(raw.subarray(at, at + size))); at += size;
}
const pi = chunks.findIndex(c => c.readUInt16LE(0) === 1), pool = chunks[pi];
if (!pool || pool.readUInt32LE(12) !== 0 || pool.readUInt32LE(16) & 0x100) throw Error('Expected Godot UTF-16 unstyled string pool');
const strings = [], count = pool.readUInt32LE(8), start = pool.readUInt32LE(20);
for (let i = 0; i < count; i++) {
  let at = start + pool.readUInt32LE(28 + i * 4), length = pool.readUInt16LE(at); at += 2;
  if (length & 0x8000) {length = ((length & 0x7fff) << 16) | pool.readUInt16LE(at); at += 2;}
  strings.push(pool.subarray(at, at + length * 2).toString('utf16le'));
}
function id(s) {let i = strings.indexOf(s); if (i < 0) {i = strings.length; strings.push(s);} return i;}
const ns = id('http://schemas.android.com/apk/res/android');
const nil = 0xffffffff;
const repair = process.argv[3] === '--repair';
if (repair) {
 let found=0;
 for(const c of chunks){
  if(c.readUInt16LE(0)!==0x102||strings[c.readUInt32LE(20)]!=='provider')continue;
  const offset=16+c.readUInt16LE(24), size=c.readUInt16LE(26), count=c.readUInt16LE(28);
  const attrs=Array.from({length:count},(_,i)=>offset+i*size);
  if(!attrs.some(at=>strings[c.readUInt32LE(at+4)]==='name'&&strings[c.readUInt32LE(at+16)]==='com.recomplauncher.savedoor.RecompSaveDoor'))continue;
  const at=attrs.find(at=>strings[c.readUInt32LE(at+4)]==='authorities');
  if(at===undefined)throw Error('Missing provider authority');
  const target=id('de.edremix.moonpatrolnative.recompsaves');c.writeUInt32LE(target,at+8);c.writeUInt32LE(target,at+16);found++;
 }
 if(found!==1)throw Error('Expected exactly one exported save provider');
}
function attr(name, value, type = 3) {const b = Buffer.alloc(20); b.writeUInt32LE(ns,0); b.writeUInt32LE(id(name),4); b.writeUInt32LE(type === 3 ? id(value) : nil,8); b.writeUInt16LE(8,12); b[15]=type; b.writeUInt32LE(type === 3 ? id(value) : value >>> 0,16); return b;}
function element(name, attrs = []) {const b = Buffer.alloc(36); b.writeUInt16LE(0x102,0); b.writeUInt16LE(16,2); b.writeUInt32LE(36+attrs.length*20,4); b.writeUInt32LE(1,8); b.writeUInt32LE(nil,12); b.writeUInt32LE(nil,16); b.writeUInt32LE(id(name),20); b.writeUInt16LE(20,24); b.writeUInt16LE(20,26); b.writeUInt16LE(attrs.length,28); return Buffer.concat([b,...attrs]);}
function end(name) {const b=Buffer.alloc(24); b.writeUInt16LE(0x103,0); b.writeUInt16LE(16,2); b.writeUInt32LE(24,4); b.writeUInt32LE(1,8); b.writeUInt32LE(nil,12); b.writeUInt32LE(nil,16); b.writeUInt32LE(id(name),20); return b;}
const provider = [element('provider',[attr('name','com.recomplauncher.savedoor.RecompSaveDoor'),attr('authorities','de.edremix.moonpatrolnative.recompsaves'),attr('exported',0xffffffff,0x12)]), element('meta-data',[attr('name','recomplauncher.saves'),attr('value','{files}/states;{files}/settings')]),end('meta-data'),end('provider')];
const queries = [element('queries'),element('package',[attr('name','com.recomplauncher.app')]),end('package'),end('queries')];
const result = []; let application = 0, manifest = 0;
for (const c of chunks) {
  if (c.readUInt16LE(0) === 0x103) {const name = strings[c.readUInt32LE(20)]; if (name === 'application') {if(!repair)result.push(...provider); application++;} if (name === 'manifest') {if(!repair)result.push(...queries); manifest++;}}
  result.push(c);
}
if (application !== 1 || manifest !== 1) throw Error('Expected exactly one application and manifest');
const data = [], offsets = []; let position = 0;
for (const s of strings) {if(s.length > 32767)throw Error('String too long'); const b = Buffer.alloc(2+s.length*2+2); b.writeUInt16LE(s.length,0); b.write(s,2,'utf16le'); offsets.push(position); data.push(b); position += b.length;}
const head = Buffer.alloc(28+offsets.length*4); head.writeUInt16LE(1,0); head.writeUInt16LE(28,2); const pad=Buffer.alloc((4-position%4)%4); head.writeUInt32LE(head.length+position+pad.length,4); head.writeUInt32LE(strings.length,8); head.writeUInt32LE(head.length,20); offsets.forEach((v,i)=>head.writeUInt32LE(v,28+i*4)); result[pi] = Buffer.concat([head,...data,pad]);
// Android resource-map entries are indexed by string index. Existing attribute names
// retain their indices; all attributes we use already exist in the pinned template.
for(const name of ['name','authorities','exported','value'])if(strings.indexOf(name)>=count)throw Error('Missing template resource attribute: '+name);
const header=Buffer.from(raw.subarray(0,8)); header.writeUInt32LE(8+result.reduce((n,c)=>n+c.length,0),4); fs.writeFileSync(input,Buffer.concat([header,...result]));
console.log('SAVE DOOR MANIFEST PASS: private states/settings only; launcher visibility declared');


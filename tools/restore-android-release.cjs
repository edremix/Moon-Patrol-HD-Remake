// Byte-exact transfer of an already signed APK; this never signs or builds a game.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),zlib=require('zlib');
const meta=JSON.parse(fs.readFileSync(path.join(__dirname,'../android/release-1.1.1.json'),'utf8'));
const [baseFile,patchFile,output]=process.argv.slice(2);
if(!baseFile||!patchFile||!output)throw Error('Pass official Android template, transfer gzip, and new output APK');
const hash=b=>crypto.createHash('sha256').update(b).digest('hex');
const base=fs.readFileSync(baseFile),packed=fs.readFileSync(patchFile);
if(hash(base)!==meta.template_sha256||hash(packed)!==meta.transfer_sha256)throw Error('Untrusted transfer input');
const delta=JSON.parse(zlib.gunzipSync(packed,{maxOutputLength:8388608}).toString('utf8'));
if(delta.format!==1||delta.baseSha256!==meta.template_sha256||delta.outputSha256!==meta.sha256||delta.bytes!==meta.bytes||!Array.isArray(delta.segments)||delta.segments.length>1000)throw Error('Invalid transfer metadata');
let size=0;const chunks=[];
for(const segment of delta.segments){
 let bytes;
 if(Array.isArray(segment.copy)){
  const [offset,length]=segment.copy;
  if(!Number.isSafeInteger(offset)||!Number.isSafeInteger(length)||offset<0||length<0||offset+length>base.length)throw Error('Invalid template range');
  bytes=base.subarray(offset,offset+length);
 }else if(typeof segment.literal==='string')bytes=Buffer.from(segment.literal,'base64');
 else throw Error('Invalid transfer segment');
 size+=bytes.length;if(size>meta.bytes)throw Error('Transfer output too large');chunks.push(bytes);
}
const apk=Buffer.concat(chunks);
if(apk.length!==meta.bytes||hash(apk)!==meta.sha256)throw Error('Signed APK is not byte-exact');
fs.writeFileSync(output,apk,{flag:'wx'});
console.log('ANDROID TRANSFER PASS: exact locally verified APK bytes and original signing certificate preserved; no signing key needed.');
console.log('SHA256 '+meta.sha256);

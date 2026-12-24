// Inspect the exported APK, including all decompressed entry hashes.
const fs=require('fs'),path=require('path'),zlib=require('zlib'),crypto=require('crypto');
const file=process.argv[2];if(!file)throw Error('Pass the exported ROM-import APK');
const raw=fs.readFileSync(file),manifest=fs.readFileSync(path.join(__dirname,'../installer/rom-manifest.txt'),'utf8');
const romHashes=new Set(manifest.trim().split(/\r?\n/).map(line=>line.split('|')[0]));
let end=-1;for(let i=raw.length-22;i>=Math.max(0,raw.length-65557);i--)if(raw.readUInt32LE(i)===0x06054b50){end=i;break}
if(end<0)throw Error('Invalid APK ZIP');
let cursor=raw.readUInt32LE(end+16),count=raw.readUInt16LE(end+10);const entries=new Map();
for(let i=0;i<count;i++){
 if(raw.readUInt32LE(cursor)!==0x02014b50)throw Error('Invalid APK directory');
 const method=raw.readUInt16LE(cursor+10),size=raw.readUInt32LE(cursor+24),packed=raw.readUInt32LE(cursor+20),n=raw.readUInt16LE(cursor+28),x=raw.readUInt16LE(cursor+30),comment=raw.readUInt16LE(cursor+32),local=raw.readUInt32LE(cursor+42);
 const name=raw.subarray(cursor+46,cursor+46+n).toString('utf8');cursor+=46+n+x+comment;
 if(/(^|\/)(ROMs|GameData|rom-data)(\/|$)|(^|\/)(original_course\.json|motion-reference\.json|sprites\.png|tiles\.png|background[0-2]\.png)(\.|$)|\.(zip|wav|ogg|mp3|rom|keystore|jks)$/i.test(name))throw Error('Original material or secret path: '+name);
 const start=local+30+raw.readUInt16LE(local+26)+raw.readUInt16LE(local+28),compressed=raw.subarray(start,start+packed);
 const bytes=method===0?compressed:method===8?zlib.inflateRawSync(compressed):null;
 if(!bytes||bytes.length!==size)throw Error('Invalid APK entry: '+name);
 if(romHashes.has(crypto.createHash('sha1').update(bytes).digest('hex')))throw Error('Known ROM bytes: '+name);
 entries.set(name,bytes);
}
const xml=entries.get('AndroidManifest.xml'),dex=entries.get('classes2.dex');
if(!xml||!dex||!entries.has('assets/rom-manifest.txt'))throw Error('Missing document bridge or ROM metadata');
for(const name of ['Project-NOTICE.txt','Project-GPL3.txt','Godot-LICENSE.txt','Godot-Third-Party.txt','Rajdhani-OFL.txt','Oxanium-OFL.txt'])if(!entries.has('assets/legal/'+name))throw Error('Missing bundled notice: '+name);
if(!xml.includes(Buffer.from('com.godot.game.ImportAp','utf16le'))&&!xml.includes(Buffer.from('com.godot.game.ImportAp')))throw Error('SAF Activity not registered');
for(const permission of ['android.permission.INTERNET','android.permission.MANAGE_EXTERNAL_STORAGE','android.permission.READ_EXTERNAL_STORAGE','android.permission.WRITE_EXTERNAL_STORAGE'])if(xml.includes(Buffer.from(permission))||xml.includes(Buffer.from(permission,'utf16le')))throw Error('Unexpected permission: '+permission);
for(const value of ['Lcom/godot/game/ImportAp;','openDocument','getResult','android.intent.action.OPEN_DOCUMENT'])if(!dex.includes(Buffer.from(value)))throw Error('Missing SAF bridge symbol: '+value);
for(const value of ['com.recomplauncher.savedoor.RecompSaveDoor','de.edremix.moonpatrolnative.recompsaves','recomplauncher.saves','{files}/states;{files}/settings','com.recomplauncher.app'])if(!xml.includes(Buffer.from(value))&&!xml.includes(Buffer.from(value,'utf16le')))throw Error('Missing save-door manifest registration: '+value);
for(const value of ['Lcom/recomplauncher/savedoor/RecompSaveDoor;','d8da33070e8d7a714ec7fc5af25bec00656410276c8b9b9d7d13e7996cace3c5'])if(!dex.includes(Buffer.from(value)))throw Error('Missing official save-door identity check');
console.log('ANDROID APK AUDIT PASS: '+count+' entries; no ROMs or generated original graphics/course/audio; SAF bridge present; no Internet or broad storage permissions.');
console.log('SHA256 '+crypto.createHash('sha256').update(raw).digest('hex'));

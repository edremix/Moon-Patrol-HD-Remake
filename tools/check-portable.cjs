// Inspect the portable ZIP itself, not just the source used to build it.
const fs=require('fs'),path=require('path'),zlib=require('zlib'),crypto=require('crypto');
const archive=process.argv[2];if(!archive)throw Error('Pass the Windows portable ZIP');
const raw=fs.readFileSync(archive),roms=new Set(fs.readFileSync(path.join(__dirname,'../installer/rom-manifest.txt'),'utf8').trim().split(/\r?\n/).map(line=>line.split('|')[0]));
let end=-1;for(let i=raw.length-22;i>=Math.max(0,raw.length-65557);i--)if(raw.readUInt32LE(i)===0x06054b50){end=i;break}
if(end<0)throw Error('Invalid portable ZIP');
const names=new Set();let cursor=raw.readUInt32LE(end+16),profile;
for(let i=0;i<raw.readUInt16LE(end+10);i++){
 if(raw.readUInt32LE(cursor)!==0x02014b50)throw Error('Invalid ZIP directory');
 const method=raw.readUInt16LE(cursor+10),size=raw.readUInt32LE(cursor+24),packed=raw.readUInt32LE(cursor+20),n=raw.readUInt16LE(cursor+28),x=raw.readUInt16LE(cursor+30),comment=raw.readUInt16LE(cursor+32),local=raw.readUInt32LE(cursor+42);
 const name=raw.subarray(cursor+46,cursor+46+n).toString('utf8').replaceAll('\\','/');cursor+=46+n+x+comment;
 if(/(^|\/)(GameData|ROMs|recompdata|cache|states)(\/|$)|(^|\/)(original_course\.json|motion-reference\.json|sprites\.png|tiles\.png|background[0-2]\.png|score\.cfg|portable\.txt)$|\.(wav|ogg|mp3|zip|apk|keystore|jks|mps)$/i.test(name))throw Error('Private/generated data in ZIP: '+name);
 if(/(^|\/)(setup|uninstall)[^/]*\.exe$/i.test(name))throw Error('Installer in portable ZIP');
 const start=local+30+raw.readUInt16LE(local+26)+raw.readUInt16LE(local+28),compressed=raw.subarray(start,start+packed),bytes=method===0?compressed:method===8?zlib.inflateRawSync(compressed):null;
 if(!bytes||bytes.length!==size)throw Error('Invalid ZIP entry: '+name);
 if(roms.has(crypto.createHash('sha1').update(bytes).digest('hex')))throw Error('Known ROM bytes: '+name);
 if(name==='recomplauncher.json')profile=JSON.parse(bytes.toString('utf8'));
 names.add(name);
}
if(!profile||JSON.stringify(profile)!==JSON.stringify(JSON.parse(fs.readFileSync(path.join(__dirname,'../recomplauncher.json'),'utf8'))))throw Error('Missing or stale root descriptor');
for(const name of [...profile.start.program,...profile.prepare.program,'Runtime/Moon-Patrol-Game.exe','ImportTools/node.exe','ImportTools/fbneo_libretro.dll','ImportTools/RenderAudio.exe','ImportTools/import-rom.cjs','ImportTools/Node-LICENSE.txt','ImportTools/FBNeo-LICENSE.txt','ImportTools/MAME-LICENSE.txt','Docs/licenses/Godot-LICENSE.txt','Docs/licenses/Rajdhani-OFL.txt','Docs/licenses/Oxanium-OFL.txt','Docs/licenses/RecompAchievements-LICENSE.txt','Docs/ACHIEVEMENTS.md','Docs/achievements.template.json'])if(!names.has(name))throw Error('Missing package dependency: '+name);
console.log('PORTABLE AUDIT PASS: '+names.size+' entries; current root descriptor and every program/helper/license present; no installer, ROMs, generated original assets, player data or keys.');
console.log('SHA256 '+crypto.createHash('sha256').update(raw).digest('hex'));

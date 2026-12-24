// Audit tracked source (or an unpacked source archive), never private ignored data.
const fs=require('fs'),path=require('path'),cp=require('child_process'),crypto=require('crypto');
const root=path.resolve(__dirname,'..');
const known=new Set(fs.readFileSync(path.join(root,'installer/rom-manifest.txt'),'utf8').trim().split(/\r?\n/).map(l=>l.split('|')[0]));
const allowedBinary=new Set(['game/assets/icon.png','game/assets/icon.ico','game/assets/icon-adaptive-background.png','game/assets/icon-adaptive-foreground.png','game/assets/icon-adaptive-monochrome.png','game/assets/hd/font-atlas.png','game/assets/hd/Rajdhani-SemiBold.ttf','game/assets/hd/Oxanium-Variable.ttf','docs/screenshots/16-9.png','docs/screenshots/32-9.png','docs/screenshots/title.png','docs/screenshots/opening.png','docs/screenshots/minefield.png','docs/screenshots/slopes.png','docs/screenshots/save-states.png','docs/screenshots/installer.png','launcher/assets/moon-patrol-hd-remake-logo.png','launcher/assets/moon-patrol-launcher-background.jpg']);
const git=cp.spawnSync('git',['ls-files','--cached','--others','--exclude-standard','-z'],{cwd:root,encoding:'utf8'});
let files=git.status===0?git.stdout.split('\0').filter(Boolean):[];
function walk(dir){for(const entry of fs.readdirSync(dir,{withFileTypes:true})){if(['.git','.godot','build','dist','local'].includes(entry.name))continue;const file=path.join(dir,entry.name);if(entry.isSymbolicLink())throw Error('Symlink not permitted: '+file);if(entry.isDirectory())walk(file);else files.push(path.relative(root,file).replaceAll('\\','/'));}}
if(!files.length)walk(root);
const errors=[];
for(const name of files){
 const n=name.replaceAll('\\','/'),file=path.resolve(root,n);
 if(!file.startsWith(root+path.sep)){errors.push('Outside repository: '+n);continue;}
 if(/(^|\/)(roms|gamedata|importtools|\.godot)(\/|$)/i.test(n)||/(^|\/)(original_course\.json|motion-reference\.json|asset-manifest\.json|sprites\.png|tiles\.png|background[0-2]\.png)$/i.test(n)||/\/assets\/music\//i.test(n))errors.push('Original/generated data path: '+n);
 if(/\.(zip|7z|rar|apk|pck|exe|dll|wav|ogg|mp3|flac|rom|bin|keystore|jks|pfx|pem)$/i.test(n)||/(^|\/)\.env(?:\.|$)/.test(n))errors.push('Forbidden archive/binary/secret: '+n);
 if(/\.(png|ico|ttf|jpe?g|gif|webp|bmp)$/i.test(n)&&!allowedBinary.has(n))errors.push('Image/font not on source allowlist: '+n);
 const bytes=fs.readFileSync(file),sha=crypto.createHash('sha1').update(bytes).digest('hex');
 if(known.has(sha))errors.push('Known ROM bytes: '+n);
 if(bytes.subarray(0,4).equals(Buffer.from([0x50,0x4b,3,4]))||bytes.subarray(0,2).toString()==='MZ'||bytes.subarray(0,4).toString()==='RIFF')errors.push('Unexpected archive/executable/audio signature: '+n);
 if(!allowedBinary.has(n)){
  const text=bytes.toString('utf8');
  if(/-----BEGIN [A-Z ]*PRIVATE KEY-----/.test(text)||/gh[pousr]_[A-Za-z0-9_]{30,}/.test(text))errors.push('Potential credential: '+n);
  if(/[A-Za-z]:\\Users\\[^\s"']+/.test(text))errors.push('Private absolute profile path: '+n);
 }
}
if(errors.length){console.error(errors.join('\n'));process.exit(1)}
console.log(`ROM-FREE AUDIT PASS: ${files.length} source files; no ROMs, generated original assets, archives, executables or credentials.`);
require('./check-version-parity.cjs');

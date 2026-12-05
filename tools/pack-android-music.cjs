// Creates a PRIVATE transfer ZIP from an existing user's Windows installation.
// Never upload the resulting original-derived audio to GitHub or a release.
const fs=require('fs'),path=require('path'),crypto=require('crypto');
const input=process.argv[2],output=process.argv[3];
if(!input||!output)throw Error('Usage: node tools/pack-android-music.cjs PATH-TO-GameData PATH-TO-PRIVATE-MUSIC.zip');
const root=path.resolve(input),destination=path.resolve(output);
if(fs.existsSync(destination))throw Error('Output already exists; choose a new filename');
const index=JSON.parse(fs.readFileSync(path.join(root,'asset-index.json'),'utf8'));
const names=['main_theme','game_start','stage_clear','course_clear','game_over','life_lost'];
const crcTable=Array.from({length:256},(_,n)=>{for(let k=0;k<8;k++)n=n&1?0xedb88320^(n>>>1):n>>>1;return n>>>0});
function crc(bytes){let n=0xffffffff;for(const byte of bytes)n=crcTable[(n^byte)&255]^(n>>>8);return(n^0xffffffff)>>>0}
const chunks=[],central=[];let offset=0;
for(const name of names){
 const relative='music/'+name+'.wav',bytes=fs.readFileSync(path.join(root,relative));
 const expected=index.files.find(entry=>entry.name===relative);
 if(!expected||expected.bytes!==bytes.length||expected.sha256!==crypto.createHash('sha256').update(bytes).digest('hex'))throw Error('Generated file checksum mismatch: '+relative);
 if(bytes.length>16777216||bytes.subarray(0,4).toString()!=='RIFF'||bytes.subarray(8,12).toString()!=='WAVE')throw Error('Invalid music file: '+relative);
 const filename=Buffer.from(relative),checksum=crc(bytes),header=Buffer.alloc(30),directory=Buffer.alloc(46);
 header.writeUInt32LE(0x04034b50);header.writeUInt16LE(20,4);header.writeUInt32LE(checksum,14);header.writeUInt32LE(bytes.length,18);header.writeUInt32LE(bytes.length,22);header.writeUInt16LE(filename.length,26);
 directory.writeUInt32LE(0x02014b50);directory.writeUInt16LE(20,4);directory.writeUInt16LE(20,6);directory.writeUInt32LE(checksum,16);directory.writeUInt32LE(bytes.length,20);directory.writeUInt32LE(bytes.length,24);directory.writeUInt16LE(filename.length,28);directory.writeUInt32LE(offset,42);
 chunks.push(header,filename,bytes);central.push(directory,filename);offset+=header.length+filename.length+bytes.length;
}
const directory=Buffer.concat(central),end=Buffer.alloc(22);
end.writeUInt32LE(0x06054b50);end.writeUInt16LE(names.length,8);end.writeUInt16LE(names.length,10);end.writeUInt32LE(directory.length,12);end.writeUInt32LE(offset,16);
fs.writeFileSync(destination,Buffer.concat([...chunks,directory,end]),{flag:'wx'});
console.log('PRIVATE music ZIP created. Copy it to Android and select IMPORT OPTIONAL MUSIC ZIP. Do not publish this ZIP.');

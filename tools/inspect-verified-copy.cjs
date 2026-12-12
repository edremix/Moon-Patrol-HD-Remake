// Read-only: validate every ROM entry, emit only the archive's size/CRC metadata.
const fs=require('fs'),path=require('path'),zlib=require('zlib'),crypto=require('crypto');
const b=fs.readFileSync(process.argv[2]);
if(b.length>4194304)throw Error('Archive too large');
let end=-1;for(let i=b.length-22;i>=Math.max(0,b.length-65557);i--)if(b.readUInt32LE(i)===0x06054b50){end=i;break;}
if(end<0)throw Error('Invalid ZIP');
const table=Array.from({length:256},(_,n)=>{for(let k=0;k<8;k++)n=n&1?0xedb88320^(n>>>1):n>>>1;return n>>>0;});
function crc(bytes){let n=0xffffffff;for(const x of bytes)n=table[(n^x)&255]^(n>>>8);return ((n^0xffffffff)>>>0).toString(16).padStart(8,'0');}
let cursor=b.readUInt32LE(end+16);const entries=new Map();
const count=b.readUInt16LE(end+10);if(count>100)throw Error('Too many entries');
for(let i=0;i<count;i++){
 if(b.readUInt32LE(cursor)!==0x02014b50)throw Error('Invalid ZIP directory');
 const method=b.readUInt16LE(cursor+10),size=b.readUInt32LE(cursor+24),packed=b.readUInt32LE(cursor+20),n=b.readUInt16LE(cursor+28),x=b.readUInt16LE(cursor+30),c=b.readUInt16LE(cursor+32),local=b.readUInt32LE(cursor+42);
 const name=b.subarray(cursor+46,cursor+46+n).toString();
 if(b.readUInt16LE(cursor+8)&1||size>1048576||name.includes('/')||name.includes('\\')||entries.has(name))throw Error('Unsupported or duplicate ROM entry');
 cursor+=46+n+x+c;
 const start=local+30+b.readUInt16LE(local+26)+b.readUInt16LE(local+28),data=b.subarray(start,start+packed);
 const raw=method===0?data:method===8?zlib.inflateRawSync(data,{maxOutputLength:1048576}):null;
 if(!raw||raw.length!==size)throw Error('Unsupported ZIP compression');entries.set(name,raw);
}
const expected=fs.readFileSync(path.join(__dirname,'../installer/rom-manifest.txt'),'utf8').trim().split(/\r?\n/);
for(const line of expected){const [sha,size,name]=line.split('|'),raw=entries.get(name);if(!raw||raw.length!==+size||crypto.createHash('sha1').update(raw).digest('hex')!==sha)throw Error('ROM mismatch: '+name);}
console.log(JSON.stringify({name:'Irem original set — verified archive variant',size:b.length,crc32:crc(b)},null,2));


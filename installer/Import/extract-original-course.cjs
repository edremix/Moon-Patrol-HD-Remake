const fs=require('fs'),crypto=require('crypto'),path=require('path');
const src=process.argv[2]||'rom-data',out=process.argv[3]||path.resolve(__dirname,'../assets/original_course.json');
const parts=[['mpa-1.3m','8c03726d6e049c3edbc277440184e31679f78258'],['mpa-2.3l','dfb2efb57378a20af6f20569f4360cde95596f93'],['mpa-3.3k','112c3c9678db8a8540a8df3708020c87fd10c91b'],['mpa-4.3j','727961b0dafa4a96b580d51013336db2a18aff1e']];
const rom=Buffer.concat(parts.map(([n,sha])=>{let b=fs.readFileSync(path.join(src,n));if(crypto.createHash('sha1').update(b).digest('hex')!==sha)throw Error('Wrong original ROM '+n);return b}));
const u8=x=>x&255,rol=x=>u8((x<<1)|(x>>7));
let wrap=0,prev=0;const raw=[];for(let p=0x2160;p<0x2692;p+=2){const pos=rom[p];if(pos<prev)wrap+=256;prev=pos;raw.push({address:p,column:wrap+pos,command:rom[p+1]})}
const markers=raw.filter(e=>(e.command&127)===6);if(markers.length!==53)throw Error('Checkpoint count');for(let i=0;i<markers.length;i++)if(markers[i].column!==i*160)throw Error('Checkpoint spacing');
function hole(command){let p=0x3000+rom[0x304a+command-7],columns=[[]],plant=false;for(let limit=0;limit<150;limit++){let v=rom[p++];if(v<128&&v>0){if(v===1)break;if(v===3)plant=true;columns.push([])}else columns[columns.length-1].push(v)}return {columns,plant,width:columns.length*8,collision:Array.from(rom.subarray(0x2e00+Math.min(command-7,4)*4,0x2e04+Math.min(command-7,4)*4))}}
const holes={};for(let c=7;c<=12;c++)holes[c]=hole(c);
function terrain(events){let row=4,mode=2,count=0,cursor=0,samples=Array(62).fill(218);for(let column=0;column<4224;column++){
 let tile;
 if(mode<3)tile=rom[0x2cb4+(mode===2?32:0)+(column%32)];else{
  const up=mode===3;count--;
  if(count<0){count=11;if(!up&&row===7){mode=2;tile=rom[0x2cd4+column%32]}else tile=up?242:240;}
  else if(!up){if(count===0)row--;let c=u8(count+243);if(c>=252)c=u8(c-12);tile=c;}
  else{if(count===9)row++;let c=u8((count^255)+242);if(c<240)c=u8(c+12);tile=c;}
 }
 if(tile===undefined)tile=240;
 let packed=rom[0x2c24+tile],a=rol(packed&0x70)|(row^31);a=rol(rol(rol(a)));
 samples.push(a,(a&248)+(packed&7));
 while(cursor<events.length&&events[cursor].column===column){let c=events[cursor++].command&127;if(c>=1&&c<=5)mode=c-1;}
 }return samples;}
const courses=[];for(let course=0;course<2;course++){const start=course*4160,end=(course+1)*4160;const records=raw.filter(e=>e.column>=start&&e.column<end).map(e=>({...e,column:e.column-start}));let ev=[];
 for(let e of records){let command=e.command&127,trigger=e.column*8;let token='control';if(command>=7&&command<=12)token=holes[command].plant?'l':'p';else if(command>=14&&command<=22)token=['s','r','r','r','m','k','b1','b2','b3'][command-14];else if(command===23)token='c';
 let o={at:trigger+280,trigger,world_x:trigger+254,section:Math.min(25,Math.floor(e.column/160)),rom_command:command,raw_command:e.command,rom_address:e.address,token};
 if(command>=7&&command<=12){o.width=holes[command].width;o.hole_columns=holes[command].columns;o.hit=holes[command].collision;}
 if(command>=14&&command<=23){let p=0x1000+(command-14)*8;o.object_type=rom[p];o.layout=rom[p+1];o.handler=rom[p+2];o.y_offset=(rom[p+3]<<24)>>24;o.collision=Array.from(rom.subarray(0x311c+rom[p]*8,0x3124+rom[p]*8));}
 ev.push(o);
 }
 courses.push({events:ev,terrain:terrain(records),markers:markers.slice(course*26,course*26+27).map(e=>(e.column-start)*8)});}
const result={source:'User supplied original Irem mpatrol ROMs',reference:'https://www.computerarcheology.com/Arcade/MoonPatrol/Code.html',roms:parts.map(([name,sha1])=>({name,sha1})),scriptStart:0x2160,scriptEndExclusive:0x2692,checkpointPixels:1280,coursePixels:33280,fps:56.737589,raw,holes,courses,controller:Array.from(rom.subarray(0x3028,0x3030)),horizontalCurve:Array.from(rom.subarray(0x3030,0x3049)),verticalProfile:Array.from(rom.subarray(0x3200,0x3300)),alienSpawns:Array.from({length:16},(_,i)=>Array.from(rom.subarray(0x3008+i*2,0x300a+i*2)))};
fs.writeFileSync(out,JSON.stringify(result));console.log('Verified ROMs; '+raw.length+' exact script pairs; 53 markers; two 33280px courses; terrain samples '+courses[0].terrain.length);


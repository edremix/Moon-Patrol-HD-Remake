// Optional developer lookup. Never used by the game or its installer.
(async()=>{
 try {
  const response=await fetch('https://recomplauncher.com/pc-catalog-web.json',{signal:AbortSignal.timeout(15000)});
  if(!response.ok)throw Error('HTTP '+response.status);
  const catalog=await response.json(),found=[];
  function visit(value){
   if(!value||typeof value!=='object')return;
   if(!Array.isArray(value)&&Object.values(value).some(v=>typeof v==='string'&&v.toLowerCase().includes('github.com/edremix/moon-patrol-hd-remake')))found.push(value);
   for(const child of Object.values(value))if(typeof child==='object')visit(child);
  }
  visit(catalog);
  if(found.length)for(const item of found)console.log('Catalog match: '+JSON.stringify(item).slice(0,4000));
  else console.log('No exact repository match in the public PC catalog; obtain the actual ID in Developer Hub.');
 }catch(error){console.log('Optional catalog lookup unavailable: '+error.message);}
})();

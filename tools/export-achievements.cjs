const fs=require('fs'),path=require('path');
const [id,output]=process.argv.slice(2);
if(!id || !/^[a-zA-Z0-9_-]+$/.test(id) || !output)throw Error('Usage: node tools/export-achievements.cjs ACTUAL_CATALOG_ID OUTPUT.json');
const template=require('../docs/achievements.template.json');
fs.writeFileSync(output,JSON.stringify({...template,game:id},null,2)+'\n');
console.log('Exported Developer Hub list for '+id+'. Review the actual catalog ID before uploading.');

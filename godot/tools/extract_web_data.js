// Pulls the skill, weapon-class, gear and enemy tables out of web-version.html into JSON for the Godot port.
const fs=require('fs'), vm=require('vm');
const src=fs.readFileSync(process.argv[2],'utf8');
function grab(name){const i=src.indexOf('\nconst '+name+'={'); if(i<0) throw new Error(name); let d=0, j=src.indexOf('{',i); for(let k=j;k<src.length;k++){const c=src[k]; if(c==='{')d++; else if(c==='}'){d--; if(d===0) return src.slice(j,k+1);}} }
const ctx={PI:Math.PI,Math};
const out={};
for(const n of ['SK','WC','EQ','ED','DROPS','SECT_ART','SECT_WHO','LOOK','SKM']){try{out[n]=vm.runInNewContext('('+grab(n)+')',ctx);}catch(e){try{const m=src.match(new RegExp('\\nconst '+n+'=(\\{.*?\\})[,;]')); out[n]=vm.runInNewContext('('+m[1]+')',ctx);}catch(e2){console.error('skip',n,e.message);}}}
const dir=process.argv[3];
const w=(f,o)=>fs.writeFileSync(dir+'/'+f,JSON.stringify(o,(k,v)=>typeof v==='function'?undefined:v,1)+'\n');
w('skills.json',out.SK); w('weapon_classes.json',out.WC); w('gear.json',out.EQ); w('enemies.json',out.ED);
w('drops.json',out.DROPS||{}); w('sects.json',{arts:out.SECT_ART,masters:out.SECT_WHO}); if(out.LOOK) w('enemy_looks.json',out.LOOK); if(out.SKM) w('skill_notes.json',out.SKM);
for(const k in out) console.log(k,Object.keys(out[k]).length);

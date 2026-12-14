const fs=require('fs');
const src=fs.readFileSync(process.argv[2],'utf8').split('\n');
const L=(a,b)=>src.slice(a-1,b).join('\n');
let S={f:{},known:[],sl:{},sk:[],al:0,lv:1,silver:0,sw:0,pot:2,ev:[],clues:[]};
const has=k=>false, clueN=()=>0, evN=()=>0, sectReady=()=>false, TAU=Math.PI*2;
const out={};
let code='const TAU=Math.PI*2; let S={f:{},known:[],sl:{},sk:[],al:0,lv:1,silver:0,sw:0,pot:2,ev:[],clues:[]}; const has=k=>false, clueN=()=>0, evN=()=>0, sectReady=()=>false;\n'+L(382,383)+'\n'+L(384,416)+'\n'+L(417,425)+'\n'+L(430,431)+'\n'+L(433,433)+'\n'+L(435,446)+'\n'+L(461,504)+'\n'+L(1171,1175)+'\n'+L(1194,1400)+'\n'+L(1466,1510)+'\n';
// areas without build/tick
let ar=L(1642,1831);
ar=ar.replace(/\n *build\(\)\{[\s\S]*?\n  \}(?=\}|,\n *tick)/g,'');
ar=ar.replace(/,\n *tick\(dt\)\{.*\}(?=\})/g,'');
code+=ar+'\n'+L(1835,1838)+'\n'+L(2114,2124)+'\n'+L(2223,2231)+'\n'+L(2430,2430)+'\n'+L(2895,2895)+'\n'+L(1933,1933)+'\n';
code+='\nreturn {CLUE,EVD,SK,SECT,SECT_ART,SECT_LV,SECT_LV0,SECT_WHO,LESSON,JH_BOOK,PAGE_RATE,PAGE_XP,BOOK_BOSS,BOOK_ELITE,ELITE_RATE,WC,CN,SKT,SKM,EQ,RAR,DROPS,SLOTS,MOVES,LOOK,ED,AREAS,AMBC,RAYS,MIST,TINT,ENDS,COMBOS,SKCOL,WPOS,EVT};';
fs.writeFileSync('code2.js',code);
const R=new Function(code)();
// keep needed move fields
const MV={}; for(const k in R.MOVES){const m=R.MOVES[k]; MV[k]={}; for(const f of ['hits','tr','mv','heavy','left','tilt','spin']) if(m[f]!==undefined) MV[k][f]=m[f];}
R.MOVES=MV;
// function sources for areas
const fsrc={};
for(const id in R.AREAS){const A=R.AREAS[id]; for(const ex of A.exits||[]) if(ex.cond){fsrc[id+'.exit.'+ex.to]=[ex.cond.toString(),ex.msg&&ex.msg.toString()];}
 for(const n of A.npcs||[]){if(n.cond) fsrc[id+'.npc.'+n.id+'.cond']=n.cond.toString(); if(n.mark) fsrc[id+'.npc.'+n.id+'.mark']=n.mark.toString();}
 for(const t of A.trig||[]) if(t.cond) fsrc[id+'.trig.'+t.key]=t.cond.toString();
 (A.spawns||[]).forEach((s,i)=>{if(s.cond) fsrc[id+'.spawn.'+i]=s.cond.toString();});}
fs.writeFileSync('data.json',JSON.stringify(R));
fs.writeFileSync('funcs.json',JSON.stringify(fsrc,null,1));
console.log(Object.keys(R).join(' '));

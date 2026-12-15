const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage();p.on('pageerror',e=>console.log('ERR',e.message));
await p.goto('file:///tmp/sf/sf.html');await p.waitForTimeout(3500);
const [src,j]=[process.argv[2],+process.argv[3]];
const res=await p.evaluate(([src,j])=>{const who=chars[1];const k=who.clips.find(k=>k.source===src)||catalog(who).find(k=>k.source===src);
 const f=k.frames[j];const out={};
 const mk=(fn)=>{const g=JSON.parse(JSON.stringify(f));fn(g);const pb=pixels(g,who.hex,j);pb.frameWidth=g.W||128;return raster(pb).toDataURL()};
 out.orig=mk(g=>{});
 out.neck=mk(g=>{const [hx,hy]=g.p[0],[sx,sy]=g.p[1];g.p[0]=[sx+(hx-sx)*1.7,sy+(hy-sy)*1.7]});
 out.arm=mk(g=>{const s=g.p[5],e=g.p[6];const dx=e[0]-s[0],dy=e[1]-s[1];g.p[6]=[s[0]+dx*1.35,s[1]+dy*1.35];if(g.free)g.free=[...g.p[6]]});
 out.squash=mk(g=>{const by=g.p[8][1];for(let i=0;i<g.p.length;i++){if(i===8||i===10)continue;g.p[i]=[g.p[i][0],by+(g.p[i][1]-by)*0.8]}});
 return out},[src,j]);
for(const k in res)fs.writeFileSync(`/tmp/sfc/exag_${k}.png`,Buffer.from(res[k].split(',')[1],'base64'));console.log('ok')
await b.close()})();

const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const srcs=process.argv.slice(2);const b=await chromium.launch();const p=await b.newPage();p.on('pageerror',e=>console.log('ERR',e.message));
await p.goto('file:///tmp/sf/sf.html');await p.waitForTimeout(3500);
for(const src of srcs){const out='/tmp/sfc/clean/'+src;fs.rmSync(out,{recursive:true,force:true});fs.mkdirSync(out,{recursive:true});
const res=await p.evaluate((src)=>{const who=chars[1];let k=who.clips.find(k=>k.source===src)||catalog(who)?.find(k=>k.source===src);if(!k)return 'none';
 const o=[];for(let j=0;j<k.frames.length;j++){const f=k.frames[j];const pb=pixels(f,who.hex,j);pb.frameWidth=f.W||128;const clean=raster(pb);const full=raster(dynamicPixels(k,j,who.hex,k.fps));
 o.push({clean:clean.toDataURL(),full:full.toDataURL(),ms:Math.round(frameMS(f,k.fps)),p:f.p,a:f.a,W:f.W||128,H:f.H||64,worldX:f.worldX,step:f.step,lock:f.lock,w:f.w,size:f.size})}return o},src);
if(typeof res==='string'){console.log(src,res);continue}
res.forEach((r,j)=>{fs.writeFileSync(`${out}/c${String(j).padStart(3,'0')}.png`,Buffer.from(r.clean.split(',')[1],'base64'));fs.writeFileSync(`${out}/f${String(j).padStart(3,'0')}.png`,Buffer.from(r.full.split(',')[1],'base64'));delete r.clean;delete r.full});
fs.writeFileSync(`${out}/meta.json`,JSON.stringify(res));console.log(src,res.length)}
await b.close()})();

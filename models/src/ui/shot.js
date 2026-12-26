// node shot.js [начало имени]: снимки окон из shots/*.html
const {chromium}=require('playwright');const fs=require('fs');const A=__dirname+'/gui/',only=process.argv[2]||'',DS=+(process.env.DS||1);
const url=(f,t)=>`data:${t};base64,`+fs.readFileSync(f).toString('base64');const F=A+'fonts/mw/package/files/merriweather-';
const css=`<meta charset=utf8><style>${['latin','cyrillic'].map(s=>`@font-face{font-family:MW;font-weight:700;src:url(${url(F+s+'-700-normal.woff2','font/woff2')});${s=='cyrillic'?'unicode-range:U+0400-04FF,U+2116':'unicode-range:U+0000-00FF,U+2000-206F'}}`).join('')}
body{margin:0;overflow:hidden;background:linear-gradient(#8ec5ef,#7fae69);font-family:MW,Montserrat,Arial,sans-serif;font-weight:700}div{position:absolute;box-sizing:border-box}canvas{position:absolute;left:0;top:0;width:100%;height:100%;border-radius:inherit}.t{display:flex;align-items:center}.t span{width:100%;line-height:1.2;paint-order:stroke fill}</style>`;
const PET=fs.existsSync(A+'pets.json')?JSON.parse(fs.readFileSync(A+'pets.json')):{};
async function draw({arts,pets,ds}){ // те же правила, что у Roblox: куски рамки не сжимаются, цвет умножается
 const load=s=>new Promise(r=>{const i=new Image();i.onload=()=>r(i);i.src=s});const I=window.I??={};for(const k in arts)I[k]??=await load(arts[k]);
 for(const d of document.querySelectorAll('div[data-p]')){if(!d.dataset.p)continue;const p=JSON.parse(d.dataset.p),w=parseFloat(d.style.width),h=parseFloat(d.style.height);if(!(w>0&&h>0))continue;
  const K=2*ds,c=document.createElement('canvas');c.width=Math.ceil(w*K);c.height=Math.ceil(h*K);const g=c.getContext('2d');g.scale(K,K);g.imageSmoothingQuality='high';d.prepend(c);
  if(p.pet){pets=window.PETS=Object.keys(pets).length?pets:window.PETS||{};const own=p.pet in pets?p.pet:Object.keys(pets).filter(k=>p.pet.startsWith(k)).sort((a,b)=>b.length-a.length)[0];if(!own)continue;const i=I[own]??=await load(pets[own]),s=Math.min(w/i.width,h/i.height)*.96;g.drawImage(i,(w-i.width*s)/2,(h-i.height*s)/2,i.width*s,i.height*s);if(!p.tint[0]){g.globalCompositeOperation='source-atop';g.fillStyle='#000';g.fillRect(0,0,w,h)}continue}
  if(p.img=='нет'){g.fillStyle='#f0f';g.fillRect(0,0,w,h);continue}
  if(p.img){const i=I[p.img];if(p.mode=='Slice'){const N=i.width,a=p.corner,b=p.far,k=a*p.scale,k2=(N-b)*p.scale;const X=[[0,a,0,k],[a,b-a,k,w-k-k2],[b,N-b,w-k2,k2]],Y=[[0,a,0,k],[a,b-a,k,h-k-k2],[b,N-b,h-k2,k2]];
    if(w<k+k2||h<k+k2)c.dataset.small=p.img;const f=(v,s)=>v.map(e=>[...e]);let XX=f(X),YY=f(Y);const fit=(v,s)=>{const m=v[0][3]+v[2][3];if(m>s){const q=s/m;v[0][1]*=q;v[0][3]*=q;v[2][0]+=v[2][1]*(1-q);v[2][1]*=q;v[2][3]*=q;v[2][2]=s-v[2][3];v[1][3]=0}};fit(XX,w);fit(YY,h);
    for(const x of XX)for(const y of YY)if(x[3]>0&&y[3]>0)g.drawImage(i,x[0],y[0],x[1],y[1],x[2],y[2],x[3],y[3])}
   else if(p.mode=='Tile'){for(let y=0;y<h;y+=p.tile)for(let x=0;x<w;x+=p.tile)g.drawImage(i,x,y,p.tile,p.tile)}
   else if(p.mode=='Stretch'&&p.rect[2]){g.drawImage(i,...p.rect,0,0,w,h)}
   else{const r=p.rect,s=Math.min(w/r[2],h/r[3]);g.drawImage(i,r[0],r[1],r[2],r[3],(w-r[2]*s)/2,(h-r[3]*s)/2,r[2]*s,r[3]*s)}
   const t=document.createElement('canvas');t.width=c.width;t.height=c.height;t.getContext('2d').drawImage(c,0,0);g.globalCompositeOperation='multiply';g.fillStyle=`rgb(${p.tint})`;if(String(p.tint)!='255,255,255')g.fillRect(0,0,w,h);if(p.grad)G(p.grad.c);g.globalCompositeOperation='destination-in';g.setTransform(1,0,0,1,0,0);g.globalAlpha=1;g.drawImage(t,0,0);if(p.a<1){g.globalAlpha=p.a;g.drawImage(c,0,0)}}
  else{g.fillStyle=`rgb(${p.fill})`;g.fillRect(0,0,w,h);g.globalCompositeOperation='multiply';G(p.grad.c);g.globalCompositeOperation='destination-in';G(p.grad.a.map(([t,a])=>[t,[0,0,0,a*p.a]]))}
  function G(k){const r=p.grad.rot*Math.PI/180,x=Math.cos(r),y=Math.sin(r),L=(Math.abs(x)*w+Math.abs(y)*h)/2,l=g.createLinearGradient(w/2-x*L,h/2-y*L,w/2+x*L,h/2+y*L);for(const [t,v] of k)l.addColorStop(t,`rgba(${v.length==3?[...v,1]:v})`);g.fillStyle=l;g.fillRect(0,0,w,h)}}
 await document.fonts.ready;const r=[];for(const d of document.querySelectorAll('.t')){const s=d.querySelector('span');let z=+d.dataset.max||16;for(;z>8;z--){d.style.fontSize=z+'px';if(s.offsetHeight<=d.clientHeight+.5&&s.scrollWidth<=d.clientWidth+.5)break}d.style.fontSize=z+'px';if(z<10&&s.innerText)r.push(z+':'+s.innerText)}
 return [r,[...document.querySelectorAll('[data-small]')].map(e=>e.dataset.small)]}
module.exports={css,draw,arts:(html)=>Object.fromEntries(['window','body','trim','card','slot','edge','stone','icons','tome1','tome2','tome3','tome4','tome5','tome6'].filter(n=>!html||html.includes(`"${n}"`)).map(n=>[n,url(A+'art/px_'+n+'.png','image/png')])),pets:()=>Object.fromEntries(Object.entries(PET).map(([k,f])=>[k,url(f,'image/png')]))};
if(require.main===module)(async()=>{const b=await chromium.launch(),pets=module.exports.pets();const files=fs.readdirSync('shots').filter(x=>x.endsWith('.html')&&x.startsWith(only));
 const one=async f=>{const w=+f.match(/-(\d+)\.html/)[1],h={740:320,1280:680,700:1425}[w];const p=await b.newPage({viewport:{width:w,height:h},deviceScaleFactor:DS});p.on('pageerror',e=>console.log(f,e.message));
 const html=fs.readFileSync('shots/'+f,'utf8'),arts=module.exports.arts(html);await p.setContent(css+html);const [small,tight]=await p.evaluate(draw,{arts,pets,ds:DS});if(small.length)console.log(f,'мелко',[...new Set(small)].slice(0,12).join(' | '));if(tight.length)console.log(f,'рамке тесно',[...new Set(tight)].join(' '));
 await p.screenshot({path:'shots/'+f.replace('html','png')});await p.close()};
 for(let i=0;i<files.length;i+=4)await Promise.all(files.slice(i,i+4).map(one));await b.close()})()

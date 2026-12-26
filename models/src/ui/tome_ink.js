// node tome_ink.js: круг знаков и шесть знаков белым. Знаки свои, ни один не похож на настоящие руны
const G=['M10 2A8 8 0 1 0 10 18A8 8 0 1 0 10 2M10 2V18','M10 2L18 17H2ZM10 10V13','M3 3H17M10 3V17M3 17H17','M10 1L18 10L10 19L2 10ZM10 8V12','M14 3A8 8 0 1 0 14 17A6.5 6.5 0 1 1 14 3M15 10H18','M3 2H17L3 18H17Z','M3 3H17V17H3ZM3 10H17','M4 13A6 6 0 0 1 16 13M2 17H18M10 2V5'];
const glyph=(i,x,y,s,r=0,c='currentColor',w=1.7)=>`<path transform="translate(${x} ${y}) rotate(${r}) scale(${s/20}) translate(-10 -10)" d="${G[i%8]}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>`;
const pol=(cx,cy,r,a)=>[cx+r*Math.cos(a),cy+r*Math.sin(a)];
function seal(R,c,o=1,n=16,gl=true){let s='';const C=R+4;s+=[R,R*.93,R*.72].map((r,i)=>`<circle cx="${C}" cy="${C}" r="${r}" fill="none" stroke="${c}" stroke-width="${i==0?2.6:1.3}"/>`).join('');
 for(let i=0;i<n;i++){const a=i*2*Math.PI/n;if(gl){const[x,y]=pol(C,C,R*.825,a);s+=glyph(i,x,y,R*.135,a*180/Math.PI+90,c,1.6)}}
 for(let i=0;i<72;i++){const a=i*Math.PI/36,[x,y]=pol(C,C,R*.93,a),[p,q]=pol(C,C,R*(i%6?.955:1),a);s+=`<path d="M${x} ${y}L${p} ${q}" stroke="${c}" stroke-width="1"/>`}
 for(let i=0;i<8;i++){const a=i*Math.PI/4+Math.PI/8,[x,y]=pol(C,C,R*.72,a),[p,q]=pol(C,C,R*.72,a+Math.PI/4*3);s+=`<path d="M${x} ${y}L${p} ${q}" stroke="${c}" stroke-width=".9" opacity=".45"/>`}
 return `<svg width="${2*C}" height="${2*C}" style="opacity:${o};overflow:visible">${s}</svg>`}
const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:512,height:512}});const A=__dirname+'/art/';
 await p.setContent('<body style="margin:0">'+seal(251,'#fff',1,16).replace(/stroke-width="([\d.]+)"/g,(_,v)=>`stroke-width="${v*1.7}"`));await p.screenshot({path:A+'ring.png',omitBackground:true});
 await p.setViewportSize({width:128,height:128});let k=0;for(const i of [0,1,3,4,5,7]){await p.setContent(`<body style="margin:0"><svg width=128 height=128>${glyph(i,64,64,104,0,'#fff',1.9)}</svg>`);await p.screenshot({path:A+`rune${++k}.png`,omitBackground:true})}await b.close()})();

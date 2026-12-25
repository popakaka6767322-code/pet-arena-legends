# post.py cover|icon вход.jpg выход.png: зарево, искры и название поверх снимка. Рядом нужна карта глубины вход_z.png, в fonts шрифт Cinzel (OFL, github.com/google/fonts)
import sys,math,random,numpy as np; from PIL import Image,ImageDraw,ImageFont,ImageFilter
kind,src,out=sys.argv[1:4]; F='/tmp/claude-0/s/360014489529/scratchpad/fonts/'
im=Image.open(src).convert('RGB'); W,H=im.size; S=W/1920 if kind=='cover' else W/1024; A=np.asarray(im).astype('f4')/255
z=np.asarray(Image.open(src.replace('.jpg','_z.png')).convert('RGB')).astype('i8'); z=((z[...,0]<<16)+(z[...,1]<<8)+z[...,2])/16777215*200
near=lambda d: np.asarray(Image.fromarray(((z<d)*255).astype('u1')).filter(ImageFilter.GaussianBlur(1.1*S))).astype('f4')[...,None]/255   # 1 там, где существо ближе d
hexc=lambda h: np.array([int(h[i:i+2],16)/255 for i in (0,2,4)],'f4'); Y,X=np.mgrid[0:H,0:W].astype('f4'); rnd=random.Random(7)
add=lambda A,m,c,k=1.: 1-(1-A)*(1-np.clip(m[...,None]*c*k,0,1))      # экран
def glow(x,y,rx,ry=None): return np.exp(-(((X-x)/rx)**2+((Y-y)/(ry or rx))**2))
def layer(draw,blur=0,ss=2):
    q=Image.new('L',(W*ss,H*ss)); draw(ImageDraw.Draw(q),ss); q=q.resize((W,H),Image.LANCZOS); return np.asarray(q.filter(ImageFilter.GaussianBlur(blur*S)) if blur else q).astype('f4')/255
def shards(x,y,n,r0,r1,w,a0=0,a1=6.283,sq=1.):       # угловатые лучи-осколки
    P=[]
    for i in range(n): a=a0+(a1-a0)*(i+rnd.random()*.8)/n; r=rnd.uniform(r0,r1); b=rnd.uniform(.08,.3)*r; v=rnd.uniform(.4,1)*w; d=(math.cos(a),math.sin(a)*sq); s=(-d[1],d[0]); m=.45*r+.55*b; P.append([(x+d[0]*b,y+d[1]*b),(x+d[0]*m+s[0]*v,y+d[1]*m+s[1]*v),(x+d[0]*r,y+d[1]*r),(x+d[0]*m-s[0]*v,y+d[1]*m-s[1]*v)])
    return lambda D,ss:[D.polygon([(p*ss,q*ss) for p,q in o],fill=255) for o in P]
def bolts(x,y,n,R,a0,a1):       # ломаные разряды, к концу тоньше
    P=[]
    for i in range(n):
        a=a0+(a1-a0)*(i+.2+rnd.random()*.6)/n; r=R*rnd.uniform(.6,1); L=[(x,y)]; k=9; side=0
        for j in range(1,k+1): side=.6*side+rnd.uniform(-.11,.11)*r; d=r*j/k; L.append((x+math.cos(a)*d-math.sin(a)*side,y+(math.sin(a)*d+math.cos(a)*side)*.8))
        P.append(L)
    def f(D,ss):
        for L in P:
            for j,(p,q) in enumerate(zip(L,L[1:])): D.line([tuple(v*ss for v in p),tuple(v*ss for v in q)],fill=255,width=max(1,round((7-.65*j)*S*ss)))
    return f
def embers(n,box,lo,hi):
    P=[(rnd.uniform(box[0],box[2])*W,rnd.uniform(box[1],box[3])*H,rnd.uniform(lo,hi)*S,rnd.uniform(-.5,.5),rnd.randint(110,255)) for _ in range(n)]
    def f(D,ss):
        for x,y,r,t,v in P: D.polygon([(p*ss,q*ss) for p,q in ((x+r*t,y-r*1.7),(x+r*.6,y),(x-r*t,y+r*1.7),(x-r*.6,y))],fill=v)
    return f
FIRE,GOLD,VIO=hexc('FF6A1C'),hexc('FFC766'),hexc('8A4BFF')
if kind=='cover':
    back=1-near(24+14); cx,cy=.497*W,.545*H
    A=add(A,glow(cx-.09*W,cy,.17*W,.30*H)*back[...,0],FIRE,.75); A=add(A,glow(cx+.09*W,cy,.17*W,.30*H)*back[...,0],VIO,.75)
    front=1-near(23)[...,0]
    for c,a0,a1 in ((FIRE,math.pi/2,1.5*math.pi),(VIO,-math.pi/2,math.pi/2)): q=np.maximum(layer(shards(cx,cy,11,90*S,470*S,7*S,a0,a1,.8)),layer(bolts(cx,cy,5,430*S,a0,a1)))*np.exp(-(np.hypot(X-cx,Y-cy)/(330*S))**2); A=add(A,np.asarray(Image.fromarray((q*255).astype('u1')).filter(ImageFilter.GaussianBlur(14*S))).astype('f4')/255*front,c,1.); A=add(A,q*front,c*.6+.4,1.1)
    A=add(A,glow(cx,cy,95*S)*front,GOLD,1.1); A=add(A,glow(cx,cy,42*S)*front,np.ones(3,'f4'),1.)
    for c,b in ((FIRE,(0,.25,.52,1)),(VIO,(.5,.2,1,1))):
        e=layer(embers(95,b,1.5,6)); A=add(A,np.asarray(Image.fromarray((e*255).astype('u1')).filter(ImageFilter.GaussianBlur(7*S))).astype('f4')/255,c,1.6); A=add(A,e,c*.6+.4)
    A*=(1-.42*np.clip(((X-W/2)/(W*.62))**2+((Y-H*.52)/(H*.75))**2-.45,0,1))[...,None]
    # название: золотые буквы с гранью, позади голов
    def text(s,size,y,track=0,wght=900):
        f=ImageFont.truetype(F+'Cinzel%5Bwght%5D.ttf',round(size*S)); f.set_variation_by_axes([wght]); w=sum(f.getlength(c)+track*S for c in s)-track*S; m=Image.new('L',(W,H)); D=ImageDraw.Draw(m); x=W/2-w/2
        for c in s: D.text((x,y*S),c,font=f,fill=255,anchor='ls'); x+=f.getlength(c)+track*S
        return m,w
    def gold(A,m,y0,y1,rim,occ):
        g=lambda r: np.asarray(m.filter(ImageFilter.GaussianBlur(r*S))).astype('f4')/255; q=np.asarray(m).astype('f4')/255; o=1-occ*near(23)[...,0]
        A=add(A,g(26)*o,FIRE,.95)
        fat=np.asarray(m.filter(ImageFilter.MaxFilter(2*round(rim*S)+1)).filter(ImageFilter.GaussianBlur(1.2*S))).astype('f4')/255*o; A=A*(1-fat[...,None])+hexc('1A0A08')*fat[...,None]
        t=np.clip((Y-y0*S)/((y1-y0)*S),0,1)[...,None]; c=np.where(t<.5,hexc('FFF3C4')*(1-t*2)+hexc('FFB23C')*t*2,hexc('D9661A')*(1-(t*2-1))+hexc('FFD27A')*(t*2-1))
        b=g(3); dy=np.roll(b,round(2*S),0)-np.roll(b,-round(2*S),0); dx=np.roll(b,round(2*S),1)-np.roll(b,-round(2*S),1); c=np.clip(c-(dy+.5*dx)[...,None]*1.1,0,1); q=(q*o)[...,None]; return A*(1-q)+c*q
    m,w=text('PET ARENA',212,218,10); A=gold(A,m,66,218,9,1)
    m,w2=text('LEGENDS',84,318,26); A=gold(A,m,258,318,6,0)
    def bars(D,ss):
        for s in (-1,1): x0=W/2+s*(w2/2+36*S); x1=W/2+s*w/2; y=290*S; D.polygon([(p*ss,q*ss) for p,q in ((x0,y),(x0+s*16*S,y-9*S),(x1,y),(x0+s*16*S,y+9*S))],fill=255)
    A=gold(A,Image.fromarray((layer(bars)*255).astype('u1')),280,300,4,1)
else:
    back=(1-near(14))[...,0]; cx,cy=.56*W,.40*H
    A=A*(1-.55*back[...,None]); q=layer(shards(cx,cy,22,.5*W,1.1*W,26*S))*np.exp(-(np.hypot(X-cx,Y-cy)/(.55*W))**2); q=np.asarray(Image.fromarray((q*255).astype('u1')).filter(ImageFilter.GaussianBlur(3*S))).astype('f4')/255
    A=add(A,glow(cx,cy,.52*W)*back,hexc('FF4A10'),1.15); A=add(A,q*back,GOLD,.38); A=add(A,glow(cx,cy,.36*W)*back,hexc('FFC23C'),1.)
    e=layer(embers(60,(0,0,1,1),3,10)); A=add(A,np.asarray(Image.fromarray((e*255).astype('u1')).filter(ImageFilter.GaussianBlur(9*S))).astype('f4')/255,FIRE,1.5); A=add(A,e,GOLD*.7+.3)
    A*=(1-.5*np.clip(((X-W/2)/(W*.6))**2+((Y-H/2)/(H*.6))**2-.55,0,1))[...,None]
A=np.clip(A,0,1); A=A+.10*(A-A*A)*(2*A-1)*2      # чуть больше контраста
im=Image.fromarray((np.clip(A,0,1)*255).astype('u1')); im=im.resize((512,512),Image.LANCZOS) if kind=='icon' and W>512 else im; im.save(out)

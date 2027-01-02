# python src/fx/frost.py ../src/shared/Props : ледяной взрыв для сценки дрейка (FxFrost), нужен numpy. Длинные острые кристаллы торчат от середины, сильнее вперёд (-Z), куда шла волна.
# Радиус 1, ноль на земле. Цвет сразу в гранях: у земли тёмная вода, к остриям белый иней.
import sys,base64,numpy as np
OUT=sys.argv[1]; rng=np.random.default_rng(6); unit=lambda v: v/np.linalg.norm(v); P,C,T=[],[],[]
RAMP=np.array([[0,18,84,118],[.3,52,150,190],[.6,128,214,238],[.85,206,244,252],[1,255,255,255]])
def tone(h,light): return np.clip([np.interp(h,RAMP[:,0],RAMP[:,k])*light for k in (1,2,3)],0,255)
def crystal(at,way,long,wide):   # шестигранник, сужается, остриё скошено
    a=unit(np.cross(way,[.3,.2,.9])); b=np.cross(way,a); q=np.arange(6)*np.pi/3+rng.uniform(0,1); rough=rng.uniform(.78,1.18,6); ring=[]
    for h,w in ((-.12,1.),(.34,1.06),(.70,.74)): ring.append([at+way*long*(h+.05*np.sin(x*2+wide*90)*(h>0))+(a*np.cos(x)+b*np.sin(x))*wide*w*r for x,r in zip(q,rough)])
    tip=at+way*long+(a*rng.normal()+b*rng.normal())*wide*.25; faces=[]
    for i in range(6):
        j=(i+1)%6; faces+=[((ring[0][i],ring[0][j],ring[1][j],ring[1][i]),(0,0,.42,.42)),((ring[1][i],ring[1][j],ring[2][j],ring[2][i]),(.42,.42,.74,.74)),((ring[2][i],ring[2][j],tip),(.74,.74,1))]
    for f,h in faces:
        f=np.array(f); n=np.cross(f[1]-f[0],f[2]-f[0])
        if n@(f.mean(0)-(at+way*long*.4))<0: f,h,n=f[::-1],h[::-1],-n
        light=rng.uniform(.82,1.12); s=len(P); P.extend(f); C.extend(tone(x*.9+.1*rng.random(),light) for x in h); T.append((s,s+1,s+2)); len(f)==4 and T.append((s,s+2,s+3))
for count,near,far,low,high,wide,lean in ((6,.0,.20,.62,.98,.085,.35),(13,.22,.50,.40,.72,.065,.75),(20,.5,.8,.20,.46,.05,1.05),(26,.78,1.,.08,.22,.035,1.3)):
    for k in range(count):
        q=k*2.39996+rng.uniform(-.25,.25); r=rng.uniform(near,far); out=np.array([np.cos(q),0,np.sin(q)]); ahead=max(0,-out[2]); long=rng.uniform(low,high)*(1+.35*ahead)
        crystal(out*r,unit(out*lean*rng.uniform(.6,1.1)*(r+.25)+np.array([0,1,0])+np.array([0,0,-.28])+rng.normal(0,.10,3)),long,wide*rng.uniform(.75,1.3))
P=np.array(P); C=np.round(np.array(C)).astype('u1'); T=np.array(T); c=(P.min(0)+P.max(0))/2; N=len(P); f=lambda x: '{ '+', '.join('%.3f'%v for v in x)+' }'
data=base64.b64encode(np.round((P-c)*2000).astype('<i2').tobytes()+C.tobytes()+bytes(N*4)+bytes([255,0,0,0])*N+T.ravel().astype('<u2').tobytes()).decode()
open(f'{OUT}/FxFrost.luau','w',encoding='utf-8',newline='\n').write('\n'.join(['-- Собрано models/src/fx/frost.py, руками не менять.','return {',f'\theight = {P[:,1].max():.2f},','\tbones = { { "Root", 0, 0, 0, 0 } },','\tmoving = {},','\tmeshes = {',f'\t\t{{ name = "Body", glow = false, color = "FFFFFF", center = {f(c)}, size = {f(np.ptp(P,0))}, verts = {N}, tris = {len(T)}, flat = 0, data = "{data}" }},','\t},','\tshapes = {','\t\t{ 0, false, false, "FFFFFF", 0, 0, 0, 0, 0, 0, 1, 1.6, 1.6, 1.6 },','\t},','}',''])); print('FxFrost',N,len(T),np.ptp(P,0).round(2))

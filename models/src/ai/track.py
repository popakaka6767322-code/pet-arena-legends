# track.py откуда куда : бег и шаг лавового волка, как он виден со спины. Нужен numpy, он есть в Python из Blender.
# Было: лапы шире бёдер, хвост висит поверх задних ног и мотается поперёк. Стало: лапы ставит почти в одну линию, как настоящий волк,
# хвост летит за ним и догоняет толчки тела, таз и плечи качаются навстречу друг другу. Длина шага и кадры те же, поэтому скорость в игре прежняя.
# откуда: копия проекта до этой правки (коммит 7647c5f). Второй раз на те же файлы не класть: хвост и крен прибавятся ещё раз.
import re,sys,base64,numpy as np
SRC,DST=sys.argv[1:3]; NAME='AshWolf'; L=32767.
# лапы: как далеко от середины передние и задние. tail: подъём каждой кости хвоста над землёй, градусы. wave: насколько и с каким опозданием хвост ходит вверх-вниз.
# side: какая доля прежнего хода вбок остаётся. roll: на сколько градусов таз и грудь кренятся к ноге, которая толкает.
LOOK={'Run':dict(front=.30,back=.34,tail=(-14,-20,-14,-4),wave=(9,13,16,18),late=.13,side=.35,roll=(5,-4)),
      'Walk':dict(front=.42,back=.44,tail=None,side=.7,roll=(1.5,-1))}
body=open(f'{SRC}/src/shared/Creatures/{NAME}.luau',encoding='utf-8').read(); B=[(a,int(b)-1,np.array([float(x) for x in o])) for a,b,*o in re.findall(r'\{ "(\w+)", (\d+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}',body)]
I={b[0]:i for i,b in enumerate(B)}; move=[0]+[int(x)-1 for x in re.search(r'moving = \{([^}]*)\}',body)[1].split(',') if x.strip()]; N=len(B)
def mat(q):
    x,y,z,w=q/np.linalg.norm(q); return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def quat(m):
    k=np.array([m[0,0]-m[1,1]-m[2,2],m[1,1]-m[0,0]-m[2,2],m[2,2]-m[0,0]-m[1,1],m[0,0]+m[1,1]+m[2,2]]); i=k.argmax(); s=np.sqrt(k[i]+1)*2
    x,y,z,w=[(s/4,(m[0,1]+m[1,0])/s,(m[0,2]+m[2,0])/s,(m[2,1]-m[1,2])/s),((m[0,1]+m[1,0])/s,s/4,(m[1,2]+m[2,1])/s,(m[0,2]-m[2,0])/s),((m[0,2]+m[2,0])/s,(m[1,2]+m[2,1])/s,s/4,(m[1,0]-m[0,1])/s),((m[2,1]-m[1,2])/s,(m[0,2]-m[2,0])/s,(m[1,0]-m[0,1])/s,s/4)][i]
    return np.array([x,y,z,w])
def turn(axis,a): a=np.radians(a); k=np.asarray(axis,float); k=k/np.linalg.norm(k); K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]]); return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def align(a,b):   # кратчайший поворот от a к b
    a,b=a/np.linalg.norm(a),b/np.linalg.norm(b); c=np.cross(a,b); s=np.linalg.norm(c); return np.eye(3) if s<1e-9 else turn(c,np.degrees(np.arctan2(s,a@b)))
def pose(R,T):
    P,M=np.zeros((N,3)),np.zeros((N,3,3))
    for i,(_,p,o) in enumerate(B): at=o+T.get(i,0); P[i],M[i]=(at,R[i]) if p<0 else (P[p]+M[p]@at,M[p]@R[i])
    return P,M
def world(R,M,i,m): R[i]=M[B[i][1]].T@m   # поставить кость так, чтобы в мире она смотрела как m
def work(clip,q,shift):
    k=LOOK[clip]; n=len(q); out=q.copy(); old=[]; worst=0
    for f in range(n): R=np.array([mat(x) for x in q[f]]); T={b:shift[f,j]/2000 for j,b in enumerate(move)}; old.append((R,T,*pose(R,T)))
    lean=np.array([o[3][I['Hips']][1,0] for o in old]); lean=lean/max(1e-6,abs(lean).max())            # куда таз кренится сейчас: туда же, но заметнее
    bounce=np.array([o[2][I['Hips']][1] for o in old]); bounce=(bounce-bounce.mean())/np.ptp(bounce)*2
    for f in range(n):
        R0,T,P0,M0=old[f]; R=R0.copy()
        R[I['Hips']]=turn((0,0,1),k['roll'][0]*lean[f])@R[I['Hips']]; P,M=pose(R,T)
        world(R,M,I['Chest'],turn((0,0,1),k['roll'][1]*lean[f])@M0[I['Chest']]); P,M=pose(R,T)
        world(R,M,I['Neck'],M0[I['Neck']]); P,M=pose(R,T)                                                # голова держится ровно
        tails=[I[f'Tail{j}'] for j in range(1,6)]
        for j,b in enumerate(tails[:-1]):
            d=P0[tails[j+1]]-P0[b]; long=np.linalg.norm(d); side=np.arctan2(d[0],abs(d[2]))*k['side']
            if k['tail']:
                t=(f/(n-1)-k['late']*(j+1))%1*(n-1); a=int(t); rise=k['tail'][j]-k['wave'][j]*(bounce[a]*(1-t+a)+bounce[min(a+1,n-1)]*(t-a))
                want=np.array([np.sin(side)*np.cos(np.radians(rise)),np.sin(np.radians(rise)),np.cos(side)*np.cos(np.radians(rise))])
            else: flat=np.hypot(d[0],d[2]); want=np.array([np.sin(side)*flat,d[1],np.cos(side)*flat])
            P,M=pose(R,T); world(R,M,b,align(P[tails[j+1]]-P[b],want)@M[b])
        P,M=pose(R,T)
        for s,sign in(('L',-1),('R',1)):
            for e in 'FB':
                up,low,foot,paw=(I[e+x+s] for x in('Up','Low','Foot','Paw')); goal=P0[paw].copy(); goal[0]=sign*k['front' if e=='F' else 'back']
                for _ in range(12):   # колено подбирает длину, бедро наводит лапу на место
                    P,M=pose(R,T); have,need=np.linalg.norm(P[paw]-P[up]),np.linalg.norm(goal-P[up]); hinge=np.cross(P[low]-P[up],P[paw]-P[low]); size=np.linalg.norm(hinge)
                    if size>1e-4:
                        arm=np.cross(hinge/size,P[paw]-P[low]); grow=arm@(P[paw]-P[up])/have
                        if abs(grow)>.05: world(R,M,low,turn(hinge,np.degrees(np.clip((need-have)/grow,-.15,.15)))@M[low]); P,M=pose(R,T)
                    world(R,M,up,align(P[paw]-P[up],goal-P[up])@M[up])
                P,M=pose(R,T); world(R,M,paw,M0[paw]); P,M=pose(R,T); worst=max(worst,np.linalg.norm(P[paw]-goal))   # ступня стоит на земле так же ровно
        for i in range(N):
            v=quat(R[i]); ref=out[f-1,i] if f else q[f,i]; out[f,i]=v if v@ref>=0 else -v
    gap=max(np.linalg.norm(mat(out[0,i])-mat(out[-1,i])) for i in range(N)); print(clip,f'лапа мимо места не больше {worst:.3f}, шов {gap:.3f}'); assert worst<.06 and gap<.02
    return out
path=f'src/shared/Moves/{NAME}.luau'; text=open(f'{SRC}/{path}',encoding='utf-8',newline='').read().replace('\r\n','\n')
for clip in LOOK:
    m=re.search(rf'(\t{clip} = \{{ seconds = [\d.]+, frames = (\d+), data = ")([^"]*)"',text); raw=np.frombuffer(base64.b64decode(m[3]),'<i2'); n=int(m[2])
    q=work(clip,raw[:n*N*4].reshape(n,N,4)/L,raw[n*N*4:].reshape(n,-1,3).astype(float)); data=base64.b64encode(np.clip(np.round(q*L),-L,L).astype('<i2').tobytes()+raw[n*N*4:].tobytes()).decode()
    assert len(data)==len(m[3]); text=text[:m.start()]+m[1]+data+'"'+text[m.end():]
open(f'{DST}/{path}','w',encoding='utf-8',newline='\n').write(text)

# paws.py откуда куда : Теневая пантера ставит лапы под себя, по-кошачьи. Нужен numpy, он есть в Python из Blender.
# В файле Blender лапы всё время стоят на широкой колее, передние далеко впереди плеч, шаг на треть длиннее кошачьего, задняя нога вытягивается в палку, а через миг складывается пополам.
# Здесь колея уже, шаг короче, тело чуть выше, а ноги в шаге и беге посчитаны заново: у задней бедро идёт вдоль плюсны, у передней запястье гнётся, только когда лапа в воздухе.
# Кадры и время те же, поэтому удары попадают туда же, а скорость шага и бега в Creatures меняется вместе с шагом.
# откуда: копия проекта сразу после blend.py. Второй раз на те же файлы не класть: шаг укоротится ещё раз.
import re,sys,base64,numpy as np
SRC,DST=sys.argv[1:3]; NAME='ShadowPanther'; L=32767.
GAIT=(7.,21.)   # скорость шага и бега в файле Blender
# lane: как далеко от середины передние и задние лапы. step: во сколько раз короче шаг. back: насколько переставить назад (меньше нуля: вперёд). up: насколько поднять тело.
# tail: какая доля хода хвоста вбок остаётся. blade: то же у лопаток. split: одна лапа пары чуть впереди другой. flex: на сколько радиан гнётся запястье в самой высокой точке шага
REST=dict(lane=(.62,.62),step=1,back=(.74,-.04),up=.18,split=(.15,-.2))
LOOK={'Idle':dict(**REST,blade=1,flex=0),
      'Walk':dict(lane=(.40,.44),step=.68,back=(.40,-.02),up=.14,blade=.55,flex=1.15,tail=.7),
      'Run':dict(lane=(.34,.38),step=.80,back=(.26,-.04),up=.05,blade=.7,flex=1.35,tail=.38)}
OTHER=REST   # удары, прыжок, падение: лапа рядом с местом стойки встаёт по-новому, ушедшая далеко летит как летела
CLIPS=['Idle','Walk','Run','Hit','Claw1','Claw2','Claw3','Heavy','Veil','Leap','Ambush','Jump','Land','Dash','Eclipse']
SOFT=('Hit','Veil','Leap','Jump','Land','Dash')   # лапы сгладить по времени
WIDE={'Veil':.45}   # тут лапы расставлены нарочно: сводим не до конца
body=open(f'{SRC}/src/shared/Creatures/{NAME}.luau',encoding='utf-8').read(); B=[(a,int(b)-1,np.array([float(x) for x in o])) for a,b,*o in re.findall(r'\{ "(\w+)", (\d+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}',body)]
I={b[0]:i for i,b in enumerate(B)}; move=[0]+[int(x)-1 for x in re.search(r'moving = \{([^}]*)\}',body)[1].split(',') if x.strip()]; N=len(B)
def mat(q):
    x,y,z,w=q/np.linalg.norm(q); return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def quat(m):
    k=np.array([m[0,0]-m[1,1]-m[2,2],m[1,1]-m[0,0]-m[2,2],m[2,2]-m[0,0]-m[1,1],m[0,0]+m[1,1]+m[2,2]]); i=k.argmax(); s=np.sqrt(k[i]+1)*2
    return np.array([(s/4,(m[0,1]+m[1,0])/s,(m[0,2]+m[2,0])/s,(m[2,1]-m[1,2])/s),((m[0,1]+m[1,0])/s,s/4,(m[1,2]+m[2,1])/s,(m[0,2]-m[2,0])/s),((m[0,2]+m[2,0])/s,(m[1,2]+m[2,1])/s,s/4,(m[1,0]-m[0,1])/s),((m[2,1]-m[1,2])/s,(m[0,2]-m[2,0])/s,(m[1,0]-m[0,1])/s,s/4)][i])
def turn(axis,a): k=np.asarray(axis,float); k=k/np.linalg.norm(k); K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]]); return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def align(a,b):   # кратчайший поворот от a к b
    a,b=a/np.linalg.norm(a),b/np.linalg.norm(b); c=np.cross(a,b); s=np.linalg.norm(c); return np.eye(3) if s<1e-9 else turn(c,np.arctan2(s,a@b))
def pose(R,T):
    P,M=np.zeros((N,3)),np.zeros((N,3,3))
    for i,(_,p,o) in enumerate(B): at=o+T.get(i,0); P[i],M[i]=(at,R[i]) if p<0 else (P[p]+M[p]@at,M[p]@R[i])
    return P,M
LEGS=[(e+s,[I[e+x+s] for x in('Up','Low','Foot','Paw')],sign,0 if e=='F' else 1) for s,sign in(('L',-1),('R',1)) for e in 'FB']
def read(text,clip):
    m=re.search(rf'(\t{clip} = \{{ seconds = [\d.]+, frames = (\d+), data = ")([^"]*)"',text); raw=np.frombuffer(base64.b64decode(m[3]),'<i2'); n=int(m[2]); return m,raw[:n*N*4].reshape(n,N,4)/L,raw[n*N*4:].reshape(n,-1,3)/2000
def frame(q,s): R=np.array([mat(x) for x in q]); T={b:s[j].copy() for j,b in enumerate(move)}; return R,T
text={k:open(f'{SRC}/src/shared/Moves/{NAME}{k}.luau',encoding='utf-8',newline='').read().replace('\r\n','\n') for k in('','Scene')}
_,q0,s0=read(text[''],'Idle'); R0,T0=frame(q0[0],s0[0]); HOME=pose(R0,T0)[0]   # прежняя стойка
HOMER=pose(R0,T0)[1]
def solve(P,leg,goal,flex):   # где колено и стопа, если лапа должна стоять в goal. Плоскость ноги смотрит вперёд
    up,lo,foot,paw=leg; hind=up in(I['BUpL'],I['BUpR']); l1,l2,l3=(np.linalg.norm(B[i][2]) for i in(lo,foot,paw)); way=goal-P[up]; d=np.linalg.norm(way)
    if hind: a,b=l1+l3,l2
    else: a,b=l1,np.sqrt(l2*l2+l3*l3+2*l2*l3*np.cos(flex))
    d2=np.clip(d,abs(a-b)+.02,(a+b)*.985); e=way/d; pole=np.array([0,0,-1. if hind else 1.]); pole=pole-e*(pole@e); pole/=np.linalg.norm(pole)
    along=(a*a+d2*d2-b*b)/(2*d2); off=np.sqrt(max(0,a*a-along*along)); first=(e*along+pole*off)/a; second=(e*(d2-along)-pole*off)/b   # направления двух частей ноги
    if hind: return first,second,first,abs(d-d2)
    axis=np.cross(second,pole); axis/=np.linalg.norm(axis); part=np.arctan2(l3*np.sin(flex),l2+l3*np.cos(flex))   # предплечье чуть впереди, кисть отстаёт
    return first,turn(axis,-part)@second,turn(axis,flex-part)@second,abs(d-d2)
def middle(q): r=q[0]; z=q*np.sign((q*r).sum(1))[:,None]; z=z.mean(0); return z/np.linalg.norm(z)
def part(a,b,k): b=b*np.sign(a@b); w=np.arccos(np.clip(a@b,-1,1)); return b if w<1e-5 else (np.sin((1-k)*w)*a+np.sin(k*w)*b)/np.sin(w)
def work(clip,q,shift):
    k=LOOK.get(clip,OTHER); walks=clip in LOOK; n=len(q); out=q.copy(); move2=shift.copy(); worst=(0,''); q=q.copy(); shift=shift.copy()
    if walks:
        for name in('ScapL','ScapR'):
            i=I[name]; m=middle(q[:-1,i]); q[:,i]=[part(m,x/np.linalg.norm(x),k['blade']) for x in q[:,i]]
            if i in move: j=move.index(i); c=shift[:-1,j].mean(0); shift[:,j]=c+(shift[:,j]-c)*k['blade']
        move2=shift.copy(); top=max(pose(*frame(q[f],shift[f]))[0][I[x]][1] for f in range(n) for x in('FPawL','FPawR'))
    near=np.ones((n,4))   # 1: лапа стоит там же, где в стойке, 0: ушла далеко, и трогать её незачем
    if not walks:
        for f in range(n): P0=pose(*frame(q[f],shift[f]))[0]; near[f]=[np.clip(1.15-np.linalg.norm(P0[leg[3]]-HOME[leg[3]])/1.7,0,1) for _,leg,_,_ in LEGS]
        near=near*near*(3-2*near); wide=np.pad(near,((3,3),(0,0)),'edge'); near=sum(wide[3+d:3+d+n]*g for d,g in zip(range(-3,4),(.06,.12,.2,.24,.2,.12,.06)))*(1-WIDE.get(clip,0))
    for f in range(n):
        R,T=frame(q[f],shift[f]); P0,M0=pose(R,T); low={}
        for j,(name,*_) in enumerate(LEGS): low[name]=near[f,j]
        lift=k['up']*min(1,np.mean(list(low.values()))); T[0]=T[0]+np.array([0,lift,0]); move2[f,0]=T[0]
        for name,(up,lo,foot,paw),sign,hind in LEGS:
            w=low[name]; goal=P0[paw].copy(); mid=HOME[paw][2]; lane=k['lane'][hind]
            if walks: goal[0]=sign*lane+(goal[0]-HOME[paw][0])*.5; goal[2]=mid+k['back'][hind]+(goal[2]-mid)*k['step']+sign*k.get('split',(0,0))[hind]
            else: goal[0]+=(sign*lane-HOME[paw][0])*w; goal[2]+=(k['back'][hind]+sign*k['split'][hind])*w
            if walks:
                P,M=pose(R,T); rise=np.clip((P0[paw][1]-HOME[paw][1])/max(.05,top-HOME[paw][1]),0,1); *ways,miss=solve(P,(up,lo,foot,paw),goal,-.12+k['flex']*rise**.8)
                for bone,nxt,d in zip((up,lo,foot),(lo,foot,paw),ways): W=align(HOMER[bone]@B[nxt][2],d)@HOMER[bone]; P,M=pose(R,T); R[bone]=M[B[bone][1]].T@W
            for _ in range(0 if walks else 24):   # колено подбирает длину, бедро наводит лапу на место
                P,M=pose(R,T); have,need=np.linalg.norm(P[paw]-P[up]),np.linalg.norm(goal-P[up]); hinge=np.cross(P[lo]-P[up],P[paw]-P[lo]); size=np.linalg.norm(hinge)
                if size>1e-4:
                    grow=np.cross(hinge/size,P[paw]-P[lo])@(P[paw]-P[up])/have
                    if abs(grow)>.05: R[lo]=M[up].T@turn(hinge,np.clip((need-have)/grow,-.15,.15))@M[lo]; P,M=pose(R,T)
                R[up]=M[B[up][1]].T@align(P[paw]-P[up],goal-P[up])@M[up]
            P,M=pose(R,T); R[paw]=M[foot].T@turn((0,1,0),sign*.16*w)@M0[paw]   # ступня так же ровно на земле, пальцы смотрят вперёд, а не наружу
            P,M=pose(R,T); miss=np.linalg.norm(P[paw]-goal); worst=max(worst,(miss,f'{name} кадр {f}'))
        for j in range(1,5 if k.get('tail') else 1):   # в беге хвост мотался поперёк
            b,c=I[f'Tail{j}'],I[f'Tail{j+1}']; d=P0[c]-P0[b]; flat=np.hypot(d[0],d[2]); side=np.arctan2(d[0],d[2])*k['tail']; P,M=pose(R,T); R[b]=M[B[b][1]].T@align(P[c]-P[b],np.array([np.sin(side)*flat,d[1],np.cos(side)*flat]))@M[b]
        for i in range(N):
            v=quat(R[i]); ref=out[f-1,i] if f else q[f,i]; out[f,i]=v if v@ref>=0 else -v
    if clip in SOFT:   # толчок и поджатие лап были за один кадр
        legs=[i for _,leg,_,_ in LEGS for i in leg]; side=np.pad(out[:,legs],((1,1),(0,0),(0,0)),'edge'); z=side[:-2]*.25+side[1:-1]*.5+side[2:]*.25; z[0],z[-1]=out[0,legs],out[-1,legs]; out[:,legs]=z/np.linalg.norm(z,axis=2,keepdims=True)
    jump=max(np.degrees(2*np.arccos(np.clip(abs((out[f,i]*out[f-1,i]).sum()/np.linalg.norm(out[f,i])/np.linalg.norm(out[f-1,i])),0,1))) for f in range(1,n) for i in range(N)); was=max(np.degrees(2*np.arccos(np.clip(abs((q[f,i]*q[f-1,i]).sum()/np.linalg.norm(q[f,i])/np.linalg.norm(q[f-1,i])),0,1))) for f in range(1,n) for i in range(N))
    gap=max(np.linalg.norm(mat(out[0,i])-mat(out[-1,i])) for i in range(N)) if walks else 0
    print(f'{clip}: мимо места до {worst[0]:.3f} ({worst[1]}), рывок за кадр {jump:.0f}° (было {was:.0f}°), шов {gap:.3f}'); assert gap<.03; assert not walks or worst[0]<.06
    return out,move2
for clip in CLIPS:
    k='Scene' if clip=='Eclipse' else ''; m,q,s=read(text[k],clip); q,s=work(clip,q,s)
    data=base64.b64encode(np.clip(np.round(q*L),-L,L).astype('<i2').tobytes()+np.round(s*2000).astype('<i2').tobytes()).decode(); assert len(data)==len(m[3]); text[k]=text[k][:m.start()]+m[1]+data+'"'+text[k][m.end():]
for k in text: open(f'{DST}/src/shared/Moves/{NAME}{k}.luau','w',encoding='utf-8',newline='\n').write(text[k])
path=f'{DST}/src/shared/Creatures/{NAME}.luau'; t=open(path,encoding='utf-8',newline='').read(); open(path,'w',encoding='utf-8',newline='').write(re.sub(r'walk = [\d.]+, run = [\d.]+','walk = %.2f, run = %.2f'%(GAIT[0]*LOOK['Walk']['step'],GAIT[1]*LOOK['Run']['step']),t,count=1))

# Скелет и движения цербера: три головы живут сами по себе, в атаке кусают по очереди, хвост-змея покачивается
from rigkit import *
from cerber import F_,B_,HC,HL,NB,TP,YAW,loc as hloc
B={'Hips':(None,(0,1.7,2.65),(0,.8,2.8)),'Spine':('Hips',(0,.8,2.8),(0,-.2,2.9)),'Chest':('Spine',(0,-.2,2.9),(0,-1.1,3.2)),'Neck':('Chest',(0,-1.0,3.3),tuple(HC+A(0,.25,-.1))),'Head':('Neck',tuple(HC+A(0,.25,-.1)),tuple(HC+A(0,-1.2,-.1))),'Jaw':('Head',tuple(HC+A(0,-.1,-.3)),tuple(HC+A(0,-1.1,-.45)))}
dr=A(sin(radians(YAW)),-cos(radians(YAW)),0)
for q,x in (('L',1),('R',-1)):
    m=lambda v: (v[0]*x,v[1],v[2]); n0=HL-dr*.25+A(0,0,-.1); B['Neck'+q]=('Chest',m(NB[1]),m(n0)); B['Head'+q]=('Neck'+q,m(n0),m(HL+dr*1.2)); B['Jaw'+q]=('Head'+q,m(HL+dr*.1+A(0,0,-.3)),m(HL+dr*1.1+A(0,0,-.45)))
P=[(0,2.1,2.8),tuple(TP[4]),tuple(TP[8]),tuple(TP[11]),tuple(TP[15]+A(0,-.4,0))]
for i in range(4): B[f'Tail{i+1}']=('Hips' if i==0 else f'Tail{i}',P[i],P[i+1])
class Ce(Quad):
    side=None
    def solve(s,l,mv,feet):   # боковые головы повторяют среднюю, но с опозданием и по-своему
        g=lambda n: A(*(*np.atleast_1d(l.get(n,0)),0,0)[:3])
        for q,x in (('L',1),('R',-1)):
            e=(s.side or {}).get(q,((0,0,0),(0,0,0),0)); l['Neck'+q]=tuple(g('Neck')*A(.8,1,.6)+A(*e[0])); l['Head'+q]=tuple(g('Head')*A(.8,1,.6)+A(*e[1])); l['Jaw'+q]=float(np.atleast_1d(l.get('Jaw',0))[0])*.9+e[2]
        return Quad.solve(s,l,mv,feet)
    def go(s,f,t,w): s.side=w; r=f(s,t); s.side=None; return r
    def idle(s,t): return s.go(Quad.idle,t,{'L':((3*S_(t,1,.3),0,5*S_(t,1,.1)),(4*S_(t,2,.2),3*S_(t),6*S_(t,1,.5)),4+4*S_(t,3)),'R':((3*S_(t,1,.7),0,5*S_(t,1,.6)),(4*S_(t,2,.6),3*S_(t,1,.4),6*S_(t,1,.9)),4+4*S_(t,3,.5))})
    def walk(s,t): return s.go(Quad.walk,t,{'L':((3*S_(t,2,.2),0,4*S_(t)),(3*S_(t,2,.4),0,4*S_(t,1,.2)),4),'R':((3*S_(t,2,.7),0,4*S_(t)),(3*S_(t,2,.9),0,4*S_(t,1,.2)),4)})
    def run(s,t): return s.go(Quad.run,t,{'L':((5*S_(t,1,.15),0,4),(-5*S_(t,1,.2),0,0),8+6*S_(t)),'R':((5*S_(t,1,.35),0,-4),(-5*S_(t,1,.4),0,0),8+6*S_(t,1,.5))})
Q=Ce(B,F_,B_,{'F':[(-1.02,-.34),(.42,-.34)],'B':[(-1.02,-.3),(.42,-.3)]},
 dict(Hips=.72,Spine=.75,Chest=1.0,Neck=.55,Head=.5,Tail1=.24,Tail2=.2,Tail3=.18,Tail4=.2,FUp=.5,FLow=.34,FFoot=.24,FPaw=.34,BUp=.56,BLow=.36,BFoot=.24,BPaw=.34),(3.0,2.3),(.3,-.1),(.5,.85),1.2,
 T=1.1,S=1.6,D=.62,lf=.42,lb=.36,neck=.6,RT=.5,RS=2.3,RD=.26,drop=.1,flex=.8,rear=.7,duck=.5,fall=dict(drop=1.2,neck=22,head=8,ff=-62,bf=-54,fy=-.8,by=-.35,tail=-6,roll=5))
BONES,SMOOTH=Q.BONES,5
H3=lambda v: np.stack([np.linalg.norm(v-HC,axis=1),np.linalg.norm(v-HL,axis=1),np.linalg.norm(v-HL*A(-1,1,1),axis=1)]).argmin(0)
SF=['','L','R']
def weights(V,names,H,T): return Q.weights(V,names,H,T)
def fix(V,W,names):
    z=np.zeros_like(W); hs=H3(V)
    for i,(c,q) in enumerate(((HC,''),(HL,'L'),(HL*A(-1,1,1),'R'))):   # голова целиком за своей костью, шея плавно до груди
        b=A(*B['Neck'+q][1]); e=A(*B['Neck'+q][2]); u=e-b; L=np.linalg.norm(u); u/=L; h=(V-b)@u; f=A(0,-1,0) if i==0 else dr*A(1 if i==1 else -1,1,1); hd=st(-.28,.0,(V-c)@f+.35*(V-c)@A(0,0,1)); nk=st(.15,.6,h); m=(hs==i)[:,None]
        w=one(names,'Head'+q)*hd[:,None]+(1-hd[:,None])*(one(names,'Neck'+q)*nk[:,None]+W*(1-nk[:,None])); z+=np.where(m,w,0)
    k=st(-.35,-.9,V[:,1])*st(2.7,3.2,V[:,2]); return W*(1-k[:,None])+z*k[:,None]
def bind(o,v,near,inv,names):
    n=len(v); O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1)); hs=H3(v)
    pick=lambda k: np.stack([O(k+q) for q in SF])[hs]
    if o=='Eyes': return islands(v,inv,lambda q,i: O('Tail4') if q[:,1].mean()>0 else O('Head'+SF[H3(q.mean(0)[None])[0]]))
    if o in('Jaws','Embers'): return pick('Jaw')
    if o=='Teeth':
        def f(q,i): k=H3(q.mean(0)[None])[0]; c=hloc(q*A(-1 if k==2 else 1,1,1),0 if k==0 else 1); return O(('Jaw' if c[:,2].min()<-.34 and np.ptp(c[:,0:2][c[:,2]<c[:,2].min()+.05],axis=0).max()>.05 else 'Head')+SF[k])
        return islands(v,inv,f)
    if o=='Claws': return islands(v,inv,lambda q,i: O(Q.paw(q.mean(0))))
    if o=='Irons':
        def f(q,i): c=q.mean(0); return O(('F' if c[1]<.3 else 'B')+'Foot'+('L' if c[0]>0 else 'R')) if c[2]<1.2 else O('Neck'+SF[H3(c[None])[0]] if abs(c[0])>.3 else 'Neck')
        return islands(v,inv,f)
    if o=='Serpent':
        W=np.zeros((n,len(names))); j=np.stack([np.linalg.norm(v-c,axis=1) for c in TP]).argmin(0)/15.; e=np.interp(j,[0,4/15,8/15,11/15,1],[0,1,2,3,3.4])
        for i in range(4): W[:,names.index(f'Tail{i+1}')]=np.clip(1.2-abs(e-i-.35),0,1)**2+1e-9
        a=st(.12,.0,j)[:,None]; return O('Hips')*a+(1-a)*W/W.sum(1,keepdims=True)
    return near(v)
def bites(t):   # три укуса подряд: левая, правая, средняя
    k=lambda *v: key(t,(0,.26,.4,.52,.64,.78,1),v); l=.35*max(0,sin(np.pi*np.clip((t-.2)/.2,0,1)))+.25*max(0,sin(np.pi*np.clip((t-.78)/.21,0,1))); ff=k(0,.05,-.8,-.85,-1.0,-.95,0); b=(k(0,0,-.15,-.2,-.3,-.25,0),0,k(0,0,10,10,14,8,0),k(0,0,8,8,12,8,0))
    Q.side={'L':((k(0,-10,22,-4,-14,-8,0),0,k(0,6,-14,-6,4,2,0)),(k(0,-6,-10,4,8,4,0),0,k(0,8,-10,-4,0,0,0)),k(0,30,-6,4,10,4,0)),'R':((k(0,-6,-12,24,-10,-6,0),0,k(0,-4,-6,14,-2,-2,0)),(k(0,-4,-8,-10,8,4,0),0,k(0,-4,-8,10,0,0,0)),k(0,10,34,-8,8,4,0))}
    r=Q.solve(dict(Hips=k(0,-3,3,3,5,3,0),Spine=(k(0,-4,2,2,5,3,0),0,k(0,4,-4,4,0,0,0)),Chest=(k(0,-7,4,4,9,5,0),0,k(0,5,-6,6,0,0,0)),Neck=k(0,-10,-8,-16,30,18,0),Head=k(0,6,-2,-10,-16,-8,0),Jaw=k(0,14,16,38,0,6,0),Tail1=k(0,10,-8,-8,-8,-4,0),Tail2=(k(0,8,-6,-6,-8,-4,0),0,10*S_(t,2)*(1-t)*t*4),Tail3=(0,0,14*S_(t,2,-.1)*(1-t)*t*4),Tail4=(k(0,-10,10,10,16,6,0),0,0)),
      A(0,k(0,.45,-.6,-.75,-1.05,-.95,0),k(0,-.04,-.1,-.1,-.24,-.18,0)),{'FL':(ff,l,l*40,l*30),'FR':(ff*.8,l*.8,l*36,l*26),'BL':b,'BR':b}); Q.side=None; return r
ANIMS=Q.anims(bites,1.2); SPEED=Q.SPEED; CAM=(3.1,27)

# serp.py: морской змей. Тело ползёт вертикальной волной (горбы бегут к хвосту и толкают вперёд), шея живёт отдельно, голова всегда держит цель
from beast import *
tau=2*np.pi; env=lambda t,a,b,c,d: st(a,b,t)*st(d,c,t); S=lambda t,k=1,p=0: sin(tau*(k*t+p))
class Serp(Beast):
    def __init__(s,bones,rad,spring,soft,**o):
        s.BONES=dict(bones); s.names=list(bones); s.o=o; s.spring,s.soft,s.stretch,s.stand,s.low=spring,soft,(),{},0.; s.FALL=(); s.need=0.; s.rad=rad   # rad: толщина у начала каждой кости
        s.ang={n:np.degrees(np.arctan2(t[2]-h[2],h[1]-t[1] if n[0]!='S' else t[1]-h[1])) for n,(p,h,t) in bones.items()}   # наклон кости к земле в покое: у шеи вперёд, у хвоста назад
    def fk(s,loc,mv,feet,shift):   # повороты звеньев заданы сразу в мире, поэтому ошибки по цепочке не копятся
        D={}; P={}
        for n,(par,h,t) in s.BONES.items(): D[n]=(D[par] if n in('Jaw',) or n[:3]=='Fin' else np.eye(3))@rot(loc.get(n,0)); P[n]=P[par]+D[par]@(A(*h)-A(*s.BONES[par][1])) if par else A(*h)+mv
        return D,P
    def rest(s,loc,extra=0.):   # на сколько сдвинуть тело, чтобы оно ровно лежало на земле
        D,P=s.fk(loc,A(0,0,0),{},{}); return -min(P[n][2]-r for n,r in s.rad.items())+extra
def MOVES(Q):
    BK=[n for n in Q.names if n[0]=='S']; NK=[n for n in Q.names if n[0]=='N']; nb=len(BK); L={n:np.linalg.norm(A(*t)-A(*h)) for n,(p,h,t) in Q.BONES.items()}; s0=np.cumsum([0]+[L[n] for n in BK]); mid=[(s0[i]+s0[i+1])/2 for i in range(nb)]; tot=s0[-1]; lam=Q.o['lam']; free=Q.o.get('free',4)      # последние звенья подняты: это хвост с плавником
    def out(loc,y=0.,x=0.,z=0.): return loc,A(x,y,Q.rest(loc,z)),{},{}
    def neck(p,yw=None): yw=yw or [0]*len(NK); return {n:(a,0,b) for n,a,b in zip(NK,p,yw)}
    def back(p=0.,yw=0.,ph=0.,k=1.,flat=0.,tl=0.):   # p: размах волны, flat: распластать, tl: поднять хвост
        r={}
        for i,n in enumerate(BK): w=st(0,.8,i/nb); t=i>=nb-free; q=tau*(k*mid[i]/lam-ph); r[n]=(p*sin(q)*(.6+.6*w)-(Q.ang[n]*flat if not t else 0)+(tl*(i-nb+free+1)/free if t else 0),0,yw*sin(q*.8-.9)*(.3+w))
        return r
    def slide(run):
        A0=(30,34)[run]; sp=1
        def f(t):
            r={}
            for i,n in enumerate(BK):
                q=tau*(mid[i]/lam+t*sp-.02); w=st(-.05,.2,i/nb); fr=i>=nb-free; sl=A0*cos(q)*w
                r[n]=((sl-Q.ang[n]) if not fr else (Q.ang[BK[nb-free-1]]*0+10*cos(q-.6)-(14+16*run)*(i-nb+free+1)/free),0,(5-2*run)*sin(q*.5+tau*t*.5*0-.6)*w)
            b=cos(tau*t); ln=((4,6,8,6,2),(12,20,28,26,16))[run]; N=neck([a+(3+2*run)*cos(tau*(t-.08*i)) for i,a in enumerate(ln)],[4*sin(tau*(t-.1*i)) for i in range(5)])
            return out({**r,**N,'Head':(4*cos(tau*(t-.45))+2*run,0,-3*sin(tau*(t-.2))),'Jaw':5+3*cos(tau*(t-.3))+6*run},0,.05*sin(tau*t))
        return f
    def idle(t):
        look=flow(t,(0,.14,.24,.4,.5,.66,.76,.92,1),(0,0,20,22,0,-2,-20,-18,0)); N=neck([(2.2+.5*i)*S(t,2,-.07*i) for i in range(5)],[look*.10*(i+1)*.5+(2+1.6*i)*S(t,1,-.08*i) for i in range(5)])
        return out({**back(3.2,7,t,1),**N,'Head':(3*S(t,2,-.4),4*S(t,1,.2),look*.8+6*S(t,1,-.4)),'Jaw':4+4*S(t,2,-.1),**{BK[-1-i]:(6*S(t,2,-.1*(4-i)),0,(12-2*i)*S(t,1,-.12*(4-i))) for i in range(4)}})
    T7=(0,.19,.35,.45,.54,.72,1)
    def bite(t):   # собрался пружиной и выстрелил головой
        k=lambda *v: flow(t,T7,v); w=16*sin(tau*4*t)*env(t,.45,.5,.6,.74)
        N=neck([k(0,-6,-12,14,18,8,0),k(0,-14,-26,34,40,18,0),k(0,-16,-34,52,58,24,0),k(0,-8,-22,62,68,28,0),k(0,6,2,58,62,24,0)],[k(0,4,6,-3,-4,0,0),k(0,8,12,-4,-6,0,0),k(0,8,12,-5,-6,0,0),k(0,4,6,-3,-4,0,0),0])
        return out({**back(k(0,8,16,-14,-12,-4,0),4,k(0,.05,.1,.3,.35,.4,.4)),**N,'Head':(k(0,2,-10,4,20,10,0),w*.5,w),'Jaw':k(3,14,34,44,-6,2,3)},k(0,.35,.55,-.95,-1.1,-.6,0))
    def hit(t):
        k=lambda *v: flow(t,(0,.15,.36,.62,1),v); N=neck([k(0,-8,-5,2,0),k(0,-18,-8,3,0),k(0,-28,-6,4,0),k(0,-34,2,5,0),k(0,-34,12,5,0)],[k(0,6,3,0,0),k(0,14,8,0,0),k(0,22,10,-2,0),k(0,26,8,-4,0),k(0,28,4,-5,0)])
        return out({**back(k(0,-8,10,3,0),k(0,10,6,0,0),.2),**N,'Head':(k(0,-44,16,6,0),k(0,16,-8,0,0),k(0,34,-6,-6,0)),'Jaw':k(3,34,16,8,3)},k(0,.3,.38,.12,0))
    def cast(t):   # вытянулся вверх и дохнул вперёд
        T=(0,.2,.34,.45,.52,.72,.88,1); k=lambda *v: flow(t,T,v); q=S(t,14)*env(t,.44,.49,.68,.78)
        N=neck([k(0,-6,-10,4,6,5,1,0),k(0,-14,-20,10,14,12,3,0),k(0,-14,-20,22,28,24,5,0),k(0,-4,-8,34,40,36,8,0),k(0,8,8,40,46,42,9,0)])
        return out({**back(k(0,8,12,-8,-10,-8,-2,0),5,.1),**N,'Head':(k(0,-20,-34,8,12,10,2,0)+q,k(0,6,8,0,0,0,0,0),0),'Jaw':k(3,8,10,46,44,40,8,3)+1.5*q},k(0,.2,.3,-.35,-.42,-.38,-.1,0))
    def buff(t):   # свечой вверх, рёв, хвост трубой
        T=(0,.17,.36,.48,.70,.85,1); k=lambda *v: flow(t,T,v); q=S(t,10)*env(t,.36,.46,.64,.76); N=neck([k(0,10,-8,-12,-11,-2,0),k(0,22,-14,-20,-19,-3,0),k(0,30,-10,-14,-13,-2,0),k(0,34,-4,-8,-8,-1,0),k(0,34,-6,-12,-11,-1,0)],[0,0,0,0,.6*q])
        return out({**back(k(0,-10,14,20,18,4,0),4,.1,1.,0,k(0,-10,26,38,36,8,0)),**N,'Head':(k(0,18,-34,-52,-50,-8,0)+q,2*q,0),'Jaw':k(3,4,24,42,38,9,3)+1.5*q})
    def ult(t):   # взвился, рухнул всем телом: волна проходит до хвоста
        T=(0,.15,.25,.35,.45,.53,.74,1); k=lambda *v: flow(t,T,v); q=S(t,12)*env(t,.45,.47,.52,.7)
        N=neck([k(0,14,-14,-22,44,52,20,0),k(0,24,-22,-32,64,72,30,0),k(0,30,-18,-30,84,88,38,0),k(0,30,-8,-14,88,92,40,0),k(0,26,-4,-6,72,76,34,0)])
        r={n:(34*sin(tau*(mid[i]/lam*.8-1.5*(t-.45)))*env(t,.45+.18*i/nb,.52+.2*i/nb,.70+.12*i/nb,.96)+k(0,-8,14,20,-6,-4,0,0)*(1-i/nb),0,0) for i,n in enumerate(BK)}
        return out({**r,**N,'Head':(k(0,14,-24,-36,34,30,8,0)+q,0,0),'Jaw':k(3,8,24,36,48,34,12,3)},k(0,.3,.35,.25,-.9,-1.0,-.6,0),0,k(0,0,.4,.8,0,0,0,0))
    def faint(t):   # обмяк: шея валится вбок и ложится на землю
        T=(0,.13,.30,.46,.58,.70,1); k=lambda *v: flow(t,T,v); e=k(0,0,.1,.8,1,.97,1); a=[Q.ang[n] for n in NK]
        N={n:(k(0,-10-3*i,6,0,0,0,0)+(a[i]-(2 if i else 4))*(1. if a[i]<=90 else 1.)*e,0,(k(0,8,-6,0,0,0,0)+(10,26,44,58,70)[i]*e)) for i,n in enumerate(NK)}
        return out({**back(k(0,8,4,0,0,0,0),k(0,4,8,12,12,12,12),.2,1.,.85*e,-k(0,-10,10,40,58,52,56)),**N,'Head':(k(0,-34,14,20,Q.ang['Head']+2,Q.ang['Head']-6,Q.ang['Head']),k(0,10,-8,18,34,30,32),k(0,14,-10,50,80,80,80)),'Jaw':k(3,34,14,22,10,12,10)},k(0,.12,.15,0,0,0,0))
    Q.SPEED={'Walk':lam*.86/1.25,'Run':lam*.84/.62}
    return {'Idle':(4.8,idle),'Walk':(1.25,slide(0)),'Run':(.62,slide(1)),'Attack':(1.1,bite),'Hit':(.6,hit),'Faint':(1.6,faint),'Cast':(1.2,cast),'Buff':(1.6,buff),'Ultimate':(1.7,ult)}

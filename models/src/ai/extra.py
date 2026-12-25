# extra.py: добавки к общим движениям: крылья, рога, лишние головы, полёт
from beast import *
tau=2*np.pi; env=lambda t,a,b,c,d: st(a,b,t)*st(d,c,t)
def wings(M,fold=58,side=False,fly=(),names=('WingA','WingB','WingC'),idle=.0,up=0.,beat=1.,amp=1.,beats=dict(Idle=1,Walk=1,Run=1)):
    """fold: на сколько градусов сложены за спину; side: крылья уже стоят вдоль спины и в деле разворачиваются в стороны; fly: движения, в которых существо летит."""
    tri=(fold,fold*.45,fold*.4); spr=(-14,-64,-22)
    def pose(kind,t):   # раскрыто (0..1), взмах вверх в градусах, наклон кромки, подгиб на обратном ходе
        c=lambda p=0,k=1: cos(tau*(k*t-p)); T9=(0,.16,.27,.38,.45,.56,.70,.84,1); k=lambda T,*v: flow(t,T,v)
        if kind in fly: n=beats[kind]; q=max(0,sin(tau*(n*t-.52))); return 1,6+(44 if kind!='Idle' else 34)*amp*c(0,n),-10*amp*sin(tau*n*t),q*amp
        if kind=='Idle': a=env(t,.44,.52,.6,.7); return .1+idle+.04*c(0,3)+.75*a,3*c(.1,3)+16*a*sin(tau*(t-.44)/.13),0,0
        if kind=='Walk': return .08+idle+.04*c(.1,2),3.5*c(.15,2),0,0
        if kind=='Run': return .3+idle+.12*c(.3),12*c(.35),0,0
        if kind=='Attack': return k(T9,0,.5,1,1,.95,.6,.3,.05,0)*(1-idle)+idle,k(T9,0,14,34,10,-34,-26,-6,2,0),0,0
        if kind=='Hit': b=env(t,0,.12,.3,.9); return idle+(.7-idle)*b,22*b+8*sin(tau*4*t)*b,0,0
        if kind=='Cast': b=env(t,.05,.34,.7,1); return idle+(1-idle)*b,20*b+3*sin(tau*9*t)*env(t,.42,.48,.7,.8),0,0
        if kind=='Buff': b=env(t,.12,.36,.68,1); return idle+(1-idle)*b,k((0,.14,.3,.42,.68,.8,1),0,-14,18,30,26,8,0)+2.5*sin(tau*8*t)*b,0,0
        if kind=='Ultimate': return idle+(1-idle)*k((0,.13,.24,.34,.4,.45,.52,.66,.82,1),0,.5,1,1,1,.9,.7,.5,.2,0),k((0,.13,.24,.34,.4,.45,.52,.66,.82,1),0,26,-26,34,20,-38,-30,-12,2,0),0,0
        return k((0,.3,.56,1),idle,.4,.45,.42),k((0,.12,.3,.6,1),0,20,6,-34,-36),0,0
    def put(kind,f):
        def g(t):
            r=f(t); e,th,tw,q=pose(kind,t); L=dict(r[0]); a=[x*e for x in spr] if side else [x*(1-e) for x in tri]; a[1]+=26*q; a[2]+=30*q; th=(th+(up if kind in fly else 0))*((.6 if side else beat) if th<0 and kind not in fly else 1)
            for n,x,b in zip(names,a,(1,.35,.3)):
                for s_,m in (('L',1),('R',-1)): L[n+s_]=(tw*b,-th*b*m-(10*q*m if n==names[1] else 0),x*m)
            return (L,*r[1:])
        return g
    return {k:(s,put(k,f)) for k,(s,f) in M.items()}
def flying(Q,h,T=.95,RT=.62,lean=(4,12),neck=(4,8)):   # четвероногий в полёте: передние лапы поджаты к груди, задние вытянуты назад, тело качает на взмахах
    def g(run):
        i=int(run); l=lean[i]
        def f(t):
            c=lambda p,k=1: cos(tau*(k*t-p)); z=h-.24*c(.12)-(.05*c(.3,2)); b=3*c(.2)
            F=lambda s_: (.55+.06*c(s_),z+.62+.05*c(s_+.1),62+5*c(s_),70); B=lambda s_: (1.15+.3*i+.07*c(s_),z+.52+.3*i+.08*c(s_),(64 if run else 46)+5*c(s_),50)
            return Q.solve(dict(Hips=(l+b,0,0),Spine=(-2-b*.6,0,0),Chest=(-2-b*.6,0,0),Neck=(neck[i]-l*.4+1.5*b,0,0),Head=(-neck[i]-l*.4-b,0,2*c(.3)),Jaw=4+3*c(.4),Tail1=(-8-5*c(.3),0,0),Tail2=(-4-4*c(.38),0,0),Tail3=(-3-4*c(.46),0,0),Tail4=(0,0,0)),A(0,.05*c(.2),z),{'FL':F(.2),'FR':F(.3),'BL':B(.25),'BR':B(.35)})
        return f
    return dict(Walk=(T,g(False)),Run=(RT,g(True)))
def horns(M,n=1.,h=1.):   # рогатые бьют рогами: голова вниз, разбег, рывок рогами вверх
    s,f=M['Attack']; T=(0,.16,.27,.38,.45,.54,.68,.84,1)
    def g(t):
        r=f(t); k=lambda *v: flow(t,T,v); L=dict(r[0]); L['Neck']=(k(0,16,34,40,32,-20,-18,-4,0)*n,0,k(0,-4,-8,0,4,8,3,0,0)); L['Head']=(k(0,12,26,24,16,-26,-14,-2,0)*h,k(0,0,-6,0,4,10,4,0,0),0); L['Jaw']=k(0,2,4,8,6,16,8,2,0); return (L,*r[1:])
    return {**M,'Attack':(s,g)}
def calm(M,k):   # длинная шея и рога: в рёве голова запрокидывается меньше, чем у волка
    s,f=M['Buff']
    def g(t): r=f(t); L=dict(r[0]); L.update({n:tuple(np.atleast_1d(L[n])*k) for n in ('Neck','Head')}); return (L,*r[1:])
    return {**M,'Buff':(s,g)}
def down(M,k):   # короткая шея или тяжёлая голова: вниз наклоняется меньше, чем у волка
    def put(f):
        def g(t):
            r=f(t); L=dict(r[0])
            for n in ('Neck','Head'): v=A(*(*np.atleast_1d(L.get(n,0)),0,0)[:3]); v[0]=k*.5*(v[0]+np.sqrt(v[0]**2+36))+(v[0]-.5*(v[0]+np.sqrt(v[0]**2+36))); L[n]=tuple(v)
            return (L,*r[1:])
        return g
    return {n:(s,put(f) if n not in LOOP else f) for n,(s,f) in M.items()}
def heads(M,face={}):   # боковые головы цербера живут сами: повторяют главную с опозданием и смотрят в свои стороны; face: куда смотрит морда (x, y), если не вперёд
    def turn(v,q): d=face.get(q,(0,-1)); v=A(*v); return A(-d[1]*v[0]-d[0]*v[1],d[0]*v[0]-d[1]*v[1],v[2])
    def put(kind,s,f):
        loop=kind in LOOP
        def g(t):
            r=f(t); L=dict(r[0])
            for q,d,x in (('L',.055,1),('R',.1,-1)):
                o=f((t-d)%1 if loop else max(0,min(1,(t-d)/(1-d))))[0]; n,h=A(*(*np.atleast_1d(o.get('Neck',0)),0,0)[:3]),A(*(*np.atleast_1d(o.get('Head',0)),0,0)[:3]); w=1 if loop else 4*t*(1-t)
                L['SNeck'+q]=tuple(turn(n*A(.8,.5,.55)+A(3*sin(tau*(3*t+d*3)),0,x*(4+6*sin(tau*(t+d*4))))*w,q)); L['SHead'+q]=tuple(turn(h*A(.8,.6,.55)+A(3*sin(tau*(2*t+d*5)),0,x*(3+9*sin(tau*(2*t+d*2))))*w,q)); j=np.atleast_1d(o.get('Jaw',0))[0]*.9+(5*max(0,sin(tau*(4*t+d*6)))*w); L['SJaw'+q]=tuple(turn((j,0,0),q)) if q in face else j
            return (L,*r[1:])
        return g
    return {k:(s,put(k,s,f)) for k,(s,f) in M.items()}
def fan(M,B):   # девять хвостов веером: в покое волна, на бегу ложатся назад, в деле раскрываются
    T=[(n,*(lambda d: d/np.hypot(*d))(A(t[0]-h[0],t[2]-h[2]))) for n,(p,h,t) in B.items() if n[:4]=='Tail' and n[4] in 'ABCDEM' and n[-1]=='1']
    def put(kind,f):
        def g(t):
            r=f(t); L=dict(r[0]); k=lambda ts,*v: flow(t,ts,v); T9=(0,.16,.27,.38,.45,.56,.70,.84,1)
            for i,(n,x,z) in enumerate(T):
                p=.09*i; s=1 if x>=0 else -1; wv=lambda m=1: sin(tau*(m*t-p))
                back,roll=dict(Idle=lambda:(3+7*wv(),5*sin(tau*(t-p-.2))),Walk=lambda:(12+6*wv(2),4*sin(tau*(2*t-p))),Run=lambda:(40+9*wv(),3*wv()),Attack=lambda:(k(T9,0,-10,-16,8,30,34,18,4,0),k(T9,0,6,10,0,-6,-8,-4,0,0)*s),Hit=lambda:(k((0,.15,.4,1),0,26,14,0),0),Faint=lambda:(k((0,.3,.6,1),0,-10,34,40),k((0,.4,1),0,0,-10)*s)).get(kind,lambda:(-16*env(t,.06,.36,.72,1)+2.5*sin(tau*9*t+i)*env(t,.3,.4,.7,.85),8*s*env(t,.06,.36,.72,1)))()
                if n[4] in 'DM' and kind!='Faint': back,roll=.6*abs(back)+env(t,.06,.36,.72,1)*7*(kind in('Buff','Cast','Ultimate')),.4*roll      # нижние хвосты не уходят под землю, когда зверь приседает
                L[n]=(-z*back,roll,x*back); L[n[:-1]+'2']=(-z*back*.45,roll*.6,x*back*.45)
            return (L,*r[1:])
        return g
    return {k:(s,put(k,f)) for k,(s,f) in M.items()}
def moth(M):   # четыре жёстких крыла бабочки: частый мелкий взмах, в деле раскрываются шире
    hz=dict(Idle=2.9,Walk=3.6,Run=5.)
    def put(kind,sec,f):
        n=max(1,round(hz.get(kind,5.)*sec)); w=lambda t: dict(Idle=0,Walk=.15,Run=.35).get(kind,.8*env(t,0,.2,.75,1)); die=kind=='Faint'
        def g(t):
            r=f(t); L=dict(r[0]); e=w(t); k=1-st(.1,.45,t) if die else 1; b=sin(tau*n*t)*(15+8*e)*k; a=cos(tau*n*t)*8*k; fold=-38*st(.3,.6,t) if die else 0
            for q,m in (('L',1),('R',-1)): L['WingA'+q]=(-a*.5,-m*(4+6*e),m*(8+b-16*e+fold)); L['WingB'+q]=(a*.4,m*(3+4*e),m*(6+b*.8-10*e+fold))
            return (L,*r[1:])
        return g
    return {k:(s,put(k,s,f)) for k,(s,f) in M.items()}

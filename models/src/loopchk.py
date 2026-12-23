# стыки: повторяемые движения сходятся начало с концом, разовые начинаются из стойки; стоящая лапа едет ровно со скоростью земли
import importlib,sys,numpy as np
def pos(a,D,mv,*_):   # третьим движения отдают сдвиги мелких костей, ногам они не важны
    P={}
    for n,(par,h,t) in a.BONES.items(): 
        P[n]=P[par]+D[par]@(np.array(h)-np.array(a.BONES[par][1])) if par else np.array(h)+mv
    return P
for N in sys.argv[1:]:
    a=importlib.import_module('anim_'+N); f=lambda k,t: a.ANIMS[k][1](t); dif=lambda x,y: max(max(np.abs(x[0][n]-y[0][n]).max() for n in x[0]),np.abs(np.array(x[1])-y[1]).max())
    r={k+' стык':dif(f(k,0),f(k,1)) for k in ('Idle','Walk','Run')}; r.update({k+' старт':dif(f(k,0),f('Idle',0)) for k in ('Attack','Cast','Buff','Ultimate','Hit','Faint')}); r['Attack конец']=dif(f('Attack',1),f('Idle',0)); r['Hit конец']=dif(f('Hit',1),f('Idle',0))
    print('LOOP',N,{k:round(float(v),3) for k,v in r.items() if v>.02} or 'ок')
    if N in ('griffin','serpent','spirit','fairy'): continue
    for k in ('Walk','Run'):
        T=a.ANIMS[k][0]; n=240; Q=[pos(a,*f(k,i/n)) for i in range(n)]; out=[]
        for q in [n for n in a.BONES if n[1:-1]=='Paw' or n[:-1]=='Foot']:
            y=np.array([p[q] for p in Q]); z0=min(p[q][2] for p in Q); vy=np.diff(y[:,1])*n/T; g=(y[:-1,2]<z0+.012); s=np.abs(vy[g]-a.SPEED[k]); out.append((round(float(g.mean()),2),round(float(np.median(s)),2) if g.any() else None))
        print('  SLIP',N,k,'скорость',round(a.SPEED[k],2),'доля на земле и промах',out)

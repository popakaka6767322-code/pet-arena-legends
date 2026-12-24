# Движения небесного дракона: те же, что у костяного, привязка своя, потому что он живой и толще
from rigkit import *
import anim_bdragon as D
from anim_bdragon import Q,BONES,wing,bite,ANIMS,SPEED
from drake import F_,B_,HO,WS,WE,WW
SMOOTH=4; CAM=(3.6,38)
LIE=dict(drop=1.78,neck=30,head=16,ff=-66,bf=-56,fy=-1.0,by=-.45,tail=-8,roll=6)
def faint(t):   # живой дракон ложится на брюхо: до земли ему дальше, чем рёбрам костяного
    o=Q.o['fall']; Q.o['fall']=LIE
    try: return Q.faint(t)
    finally: Q.o['fall']=o
ANIMS={**ANIMS,'Faint':(ANIMS['Faint'][0],faint)}
legs=lambda p: np.minimum.reduce([cone(p,J[i],J[i+1],r,r2) for J in (F_,B_) for i,(r,r2) in enumerate(((.42,.46),(.46,.4),(.4,.4),(.6,.75)))])<0
def weights(V,names,H,T):
    W=Q.weights(V,names,H,T); leg=np.array([Q.leg(n) for n in names]); p=sym(V); m=legs(p)&(p[:,0]>.3); W=W*np.where(m[:,None],leg|(V[:,2:]>2.3),~leg)+1e-12; k=((V[:,2]<.5)&(V[:,1]<2.7)&(p[:,0]>.4)); W[k]*=np.array([n[1:4]=='Paw' for n in names]); return W/W.sum(1,keepdims=True)
def fix(V,W,names):
    p=sym(V); k=(st(-2.35,-2.75,p[:,1]+.35*(5.3-p[:,2]))*(p[:,2]>4.9))[:,None]; W=W*(1-k)+one(names,'Head')*k; m=(np.minimum(cone(p,WS,WE,.4,.36),cone(p,WE,WW,.36,.45))<0)[:,None]*st(.5,.85,p[:,0])[:,None]*(p[:,2:]>3.3); return W*(1-m)+wing(V,names)*m
def bind(o,v,near,inv,names):
    n=len(v); O=lambda q: one(names,q); T_=lambda q: np.tile(O(q),(n,1)); hd=lambda c: c[1]<-2.4 and c[2]>4.3
    if o=='Eyes': return T_('Head')
    if o=='JawBone': return T_('Jaw')
    if o=='Wings': return wing(v,names)
    if o=='Teeth': return islands(v,inv,lambda q,i: O('Jaw') if q[np.ptp(q,0).argmax()*0+q[:,2].argmin()][2]>HO[2]-.62-.06 and np.ptp(q[q[:,2]<np.median(q[:,2])][:,0])>np.ptp(q[q[:,2]>=np.median(q[:,2])][:,0]) else O('Head'))
    def f(q,i):
        c=q.mean(0); s='L' if c[0]>0 else 'R'
        if o=='Tufts': return O('Tail5') if c[1]>4 else O('Jaw') if c[2]<HO[2]-.85 and c[1]<HO[1]-.4 else O('Head')
        if hd(c) or c[2]>5.6 and c[1]<-1.2 and abs(c[0])<1.4: return O('Head')
        if c[2]<.4 and abs(c[0])>.4: return O(('F' if c[1]<.3 else 'B')+'Paw'+s)
        if abs(c[0])>1.8 and c[2]>5: return O('Wing'+s)
        return near(q).mean(0)
    return islands(v,inv,f)

# Минотавр: мышцы под короткой шерстью, бычья морда в складках, лохматая грива, кованые наплечники, секира с горящими рунами
from mon import *
W1=old('minotaur'); from minotaur import SH,EL,WR,HA,LG,HC,MN,TL,CL,axv,HB,poly; from anim_minotaur import B as BN
MQ=[s for s in quills(MN,1.05,.06,'lock',7,.12)]; CQ=quills(CL,1.0,.035,'leaf',7)
for s in MQ: s['seg']=4
for s in CQ: s['seg']=5; s['o']='band'
W1.ell=(lambda e:lambda p,c,r,*a: FAR_(p) if c is HA else e(p,c,r,*a))(W1.ell); W1.chain=(lambda f:lambda p,P,k=.12: FAR_(p) if len(P)==3 and tuple(P[1][:2])==(2.08,-.72) else f(p,P,k))(W1.chain)   # старые кулаки-кубики убраны
HANDS=lambda p0: two(p0,lambda p:talon(p,(1.93,-.33,2.24),(.04,-.42,-1),(-1,-.25,.1),.108,n=3,curl=(16,30,24),wr=.22,flip=-1),lambda p:grip(p,(1.94,-.46,2.05),(1.92,-.22,2.42),.100,.088,.22,n=4))
HR_=lambda V: st(2.52,2.36,V[:,2])*(np.abs(V[:,0])>1.45)*(V[:,2]>.8)
def fbody(p0):
    p=sym(p0); d=W1.body(p0); a,b=A(*SH),A(*EL); u=b-a; f=A(*WR)-b; q=p-HC
    d=su(d,cone(p,a+u*.30+A(-.02,-.20,0),a+u*.85+A(-.02,-.14,0),.24,.15),.06); d=su(d,cone(p,a+u*.22+A(.12,.20,0),a+u*.85+A(.05,.14,0),.22,.13),.06); d=su(d,cone(p,b+f*.05+A(.14,.02,0),b+f*.65+A(.07,-.02,0),.19,.13),.06)     # руки
    d=flesh(d,p,[(*LG[0],.56),(*LG[1],.33),(*LG[2],.2)],.1); d=su(d,cone(p,(.62,.30,4.45),(.86,.34,3.60),.24,.12),.1)
    for i in range(4): d=su(d,cone(p,(.60,-.36+.04*i,3.92-.20*i),(.78,-.06+.02*i,4.05-.22*i),.06,.03),.09)                                      # зубчатые мышцы
    d=su(d,cone(p,(.10,-.62,4.72),(1.02,-.16,4.86),.08,.10),.08); d=su(d,chain(p,[(.10,-.70,4.62,.07),(.24,-.80,5.0,.08)],.03),.07)
    for i in range(4): d=su(d,cone(q,(.04,-.62-.10*i,.20-.12*i),(.24,-.50-.11*i,.12-.12*i),.040,.03),.045)                                        # складки носа
    d=su(d,cone(q,(.08,-.56,.27),(.46,-.28,.30),.07,.09),.05); d=su(d,chain(q,[(.04,-1.27,-.24,.05),(.20,-1.24,-.24,.055),(.27,-1.16,-.38,.045),(.16,-1.22,-.50,.04)],.03),.04)      # бровь, край ноздри
    d=su(d,chain(q,[(.10,-1.16,-.62,.05),(.28,-.92,-.56,.055),(.36,-.60,-.42,.04)],.03),.05); a,b=HANDS(p0); return np.maximum(np.minimum(su(d,a,.05),b),-p0[...,2])
cb=grade(W1.cbody,1.3,.95,1.1); fl=boneflow(BN); MZ=lambda V:(lambda q:inside(ell(q,(0,-1.08,-.40),(.44,.40,.36)),.12))(sym(V)-HC)
def cm(V): t=nearest(V,MQ)[1]; return mix(mix(np.broadcast_to(C(52,26,24),V.shape).copy(),C(116,56,34),st(.2,.9,t)),C(196,104,52),st(.8,1.05,t)*.6)
def ccl(V): t=nearest(V,CQ)[1]; return mix(np.broadcast_to(C(168,30,28),V.shape).copy(),C(76,14,24),st(.3,1,t))
def pcl(V,c,r,m,e):
    d,t,x,i=nearest(V,CQ); g=np.maximum(st(.80,.86,np.abs(x)),st(.035,.02,np.abs(t-.80))); s=(np.abs(V[:,0])<.2)*(V[:,1]<0)*st(.032,.018,stroke(V[:,0],V[:,2],[(-.13,2.12,-.09,1.92),(-.09,1.92,.09,1.92),(.09,1.92,.13,2.12),(0,1.92,0,1.70),(-.06,1.76,.06,1.76)])); g=np.maximum(g,s); return mix(c,C(236,180,80)*(.75+.4*noise(V*30,3))[:,None],g),r-.3*g,m+.5*g,e
def rl(V): y,z,x=axv(V); a=np.abs(y); return stroke(a,z,[(.5,1.85,.5,2.45),(.5,2.15,.8,2.4),(.5,2.15,.8,1.9),(.95,1.8,1.05,2.15),(1.05,2.15,.95,2.5)])
def pax(V,c,r,m,e):
    y,z,x=axv(V); b=poly(np.abs(y),z,HB); a=np.abs(y); s=rl(V); on=(a>.25)*(b<.0); w=st(.05,.028,s)*on; g=np.exp(-(s/.1)**2)*on; h=(np.hypot(x,y)<.135)*(b>.02); k=st(.13,.05,-b)*(a>.9); c=mix(c,C(236,236,236),k*.8); r=r-.15*k; r=r+(.7-r)*h; m=m*(1-h)
    au=(np.hypot(x,y)<.2)*(np.abs(np.abs(z-2.15)-.42)<.11); c=mix(c,C(232,168,70),au*1.); c=mix(c,C(255,110,30),g*.55); return mix(c,C(255,214,120),w),r,m*(1-w),np.clip(e+w+g*.25,0,1)
def cax(V): y,z,x=axv(V); b=poly(np.abs(y),z,HB); h=(np.hypot(x,y)<.135)*(b>.02); return mix(np.broadcast_to(C(118,112,124),V.shape).copy(),C(112,64,40)*(.7+.6*noise(V*A(14,14,3),3))[:,None],h*1.)
def par(V,c,r,m,e):   # золочёная кромка на поясе и наплечниках
    p=sym(V); k=np.maximum((np.abs(np.abs(V[:,2]-2.98)-.13)<.035)*(p[:,0]<1.2)*1.,(V[:,1]<-.55)*(np.hypot(V[:,0]/.3,(V[:,2]-2.95)/.27)<1.08)*(np.abs(V[:,2]-2.95)<.5)*1.); rg=st(.08,.05,np.linalg.norm((V-A(0,-2.2,4.86))*A(1,.6,1),axis=1)-.18); k=np.clip(np.maximum(k,rg),0,1); return mix(c,C(232,166,66)*(.8+.3*noise(V*12,3))[:,None],k*.95),r-.08*k,m,e
PARTS=[part('Body',fbody,(-2.5,-2.5,-.02),(2.5,1.2,6.1),.0135,7000,lambda V:mix(cb(V),C(112,66,48),HR_(V)*.8),(None,fur(r=.075,amp=.016,flow=fl,ro=.8,tip=.25,var=.22,dark=.6)),(lambda V:np.maximum(MZ(V),HR_(V)),hide(19,.006,.46,kd=.6)),post=clawpaint(HANDS,(74,58,54),(26,20,22))),
 part('JawBone',lambda p0:W1.jaw(sym(p0)),(-.5,-2.3,4.4),(.5,-.8,5.2),.0085,300,(196,140,104),(None,hide(13,.010,.45))),
 part('Hoofs',W1.hoof,(-1.2,-.6,-.03),(1.2,.5,.4),.0085,460,(62,46,44),(None,horn(lambda V:V[:,2]*1.4,24,.010,.45))),
 part('Horns',W1.horns,(-1.9,-1.9,5.4),(1.9,-.5,7.0),.0095,760,lambda V:mix(np.broadcast_to(C(222,198,152),V.shape).copy(),C(58,40,38),st(1.0,1.9,np.linalg.norm(sym(V)-A(.36,-.86,5.72),axis=1))),(None,horn(lambda V:np.linalg.norm(sym(V)-A(.36,-.86,5.72),axis=1)*.5,24,.022,.38))),
 part('Mane',lambda p:chain(p,TL,.05),(-.4,.4,1.2),(.4,2.1,3.2),.012,160,cm,(None,fur(r=.07,amp=.02)),(on(MQ),strips(MQ,f=14,amp=.028,root=.65,var=.28)),strips=MQ,seg=4),
 part('Cloth',None,(-.7,-1.0,1.1),(.7,1.1,3.1),.010,0,ccl,(None,strips(CQ,f=5,amp=.03,ro=.85,root=.95,var=.1,tip=.05,kd=.5)),post=pcl,strips=CQ),
 part('Armor',W1.armor,(-2.4,-2.5,2.1),(2.4,.9,6.0),.011,2700,(116,108,120),(None,metal(.36,.8,.012,.55,(120,60,32))),post=par),
 part('Axe',W1.axe,(-2.2,-2.1,.35),(-1.7,1.2,5.75),.0095,1300,cax,(None,metal(.32,.85,.012,.35)),post=pax),
 part('Eyes',W1.eyes,(-.55,-1.7,5.3),(.55,-1.3,5.6),.005,160,(255,190,60),(None,plain(.08)),post=beye(lambda p:p-HC,(.38,-.47,.1),(.1,.1,.065),(0,-16,24),(0,2),(255,176,50),(170,50,10),.9,pup=.42,look=(.7,-.7,.05)))]
CUTS={'Body':170,'Armor':130,'Axe':90}
def DENSE(n,p): return 1+.7*st(-.9,-1.2,p[:,1])*st(4.6,4.8,p[:,2]) if n=='Body' else np.full(len(p),{'Eyes':1.8,'Hoofs':.6,'Mane':.62,'Cloth':.8,'Axe':.9,'Armor':.85,'Horns':.8,'JawBone':1.3}[n])
NAME='minotaur'; GLOW=('Eyes',)

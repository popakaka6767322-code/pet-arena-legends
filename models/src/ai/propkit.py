# propkit.py: описание предмета p_<Имя> из таблицы c/props.py в том же виде, что у существ
import types,os; from aikit import *; from glb import load
exec(open(D+'/c/props.py').read())
def hue(c,d):   # поворот оттенка у цветных мест
    import colorsys; h,s,v=hsv(c); h=(h+d*(s>.35))%360/60; i=np.floor(h).astype(int)%6; f=h-np.floor(h); p,q,t=v*(1-s),v*(1-f*s),v*(1-(1-f)*s); return np.stack([np.choose(i,[v,q,p,p,t,v]),np.choose(i,[t,v,v,q,p,p]),np.choose(i,[p,p,t,v,v,q])],1)
def prop(name):
    p=T[name]
    if 'floor' in p: return types.SimpleNamespace(P=p,Z=p['z'],TRIS=p['t'],HG=10,K=1,OFF=(0,0))      # пол арены: сетку делает floor.py, размеры уже в стадах
    m=types.SimpleNamespace(GLB=f'{D}/glb/p_{p.get("glb",name)}.glb',GLOW=p.get('glow',[]),TRIS=p['t'],ROT=p.get('ROT',0),CUTS=200,AOK=.45,SAT=1.1,GAMMA=.9,POINTS=1_300_000,Z=p['z'],P=p)
    V=load(m.GLB)[0]; t=radians(m.ROT); V=V@A((cos(t),-sin(t),0),(sin(t),cos(t),0),(0,0,1)).T; V=(V-[0,0,V[:,2].min()])*10/np.ptp(V[:,2]); s=np.ptp(V,axis=0)      # в клетках: рост 10
    m.STUD=p['H']/10 if 'H' in p else p['W']/s[0] if 'W' in p else p['L']/s[1]; m.K=5.5/s.max()      # лепим в удобном размере, в игру выходит HG
    m.HG=m.STUD*10; lo=V[(V[:,2]>.8)&(V[:,2]<2)]; c=(lo[:,:2].min(0)+lo[:,:2].max(0))/2 if p.get('trunk') else (V[:,:2].min(0)+V[:,:2].max(0))/2; m.OFF=tuple(c)
    if 'white' in p: m.tint=lambda q,n,c,g: c+(np.clip(c.max(1,keepdims=True)*.5,0,1)-c)*g[:,None]      # свечение белое: игра красит его в цвет стихии или локации
    if 'hue' in p: m.tint=lambda q,n,c,g: hue(c,p['hue'])
    return m

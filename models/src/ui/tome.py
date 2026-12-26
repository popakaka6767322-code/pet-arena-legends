# tome.py папка_с_бумагой папка_кадров [имя...]: книга-лавка по кадрам, без имён снимает всё.
# spread разворот, on выбранные закладки, seal печать, f00.. полёт и раскрытие, t00.. листание.
# Точка кадра = точка разворота 1280x680; кадры полёта и листания шире, чтобы обложка не резалась краем.
import bpy,sys,math,os,json
from mathutils import Vector,Euler
K,OUT=sys.argv[1]+'/',sys.argv[2]+'/'; only=sys.argv[3:]; os.makedirs(OUT,exist_ok=True)
PW,PH=6.35,7.2; BW,BH=PW+.42,PH/2+.38; TABS=[1.62,.02,-1.58,-3.18]; HINGE=.9; WIDE=1.45
pi,sin,cos,rad=math.pi,math.sin,math.cos,math.radians
def fresh():
    global S,C,cam,co,LEA,LEA2,GOLD,GEM,GLOW,EDGE,PL,PR,SHEET,WAX
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; C=S.collection
    LEA=mat('lea',(.075,.028,.055),.42,0,0,None,.55,5); LEA2=mat('lea2',(.045,.02,.05),.5,0,0,None,.4,6)
    GOLD=mat('gold',(.95,.50,.13),.3,.9,0,None,.12,9); GEM=mat('gem',(1,.16,.012),.12,0,.95); GLOW=mat('glow',(1,.30,.04),.4,0,1.5)
    EDGE=mat('edge',(1,1,1),.9,0,0,K+'edge.png'); PL=mat('pl',(1,1,1),.85,0,0,K+'page_l.png'); PR=mat('pr',(1,1,1),.85,0,0,K+'page_r.png')
    SHEET=mat('sheet',(1,1,1),.85,0,0,K+'sheet_tex.png'); WAX=mat('wax',(.42,.02,.025),.28,0,0,None,.25,4)
    cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); C.objects.link(co); S.camera=co; cam.sensor_width=36
    co.location=(.86,0,25.5)
    w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; b=w.node_tree.nodes['Background'].inputs; b[0].default_value=(.16,.17,.26,1); b[1].default_value=.55
def mat(n,col,rough=.6,metal=0,em=0,img=None,bump=0,scale=30):
    m=bpy.data.materials.new(n); m.use_nodes=True; N=m.node_tree.nodes; L=m.node_tree.links; b=N['Principled BSDF']
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if em: b.inputs['Emission Color'].default_value=(*col,1); b.inputs['Emission Strength'].default_value=em
    if img: t=N.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(img); L.new(t.outputs[0],b.inputs['Base Color'])
    if bump:
        o=N.new('ShaderNodeTexCoord'); w=N.new('ShaderNodeTexNoise'); w.inputs['Scale'].default_value=scale; w.inputs['Detail'].default_value=8; L.new(o.outputs['Object'],w.inputs['Vector'])
        v=N.new('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value=scale*.35; L.new(o.outputs['Object'],v.inputs['Vector'])
        a=N.new('ShaderNodeMath'); a.operation='ADD'; L.new(w.outputs[0],a.inputs[0]); L.new(v.outputs[0],a.inputs[1])
        p=N.new('ShaderNodeBump'); p.inputs['Strength'].default_value=bump; p.inputs['Distance'].default_value=.06; L.new(a.outputs[0],p.inputs['Height']); L.new(p.outputs[0],b.inputs['Normal'])
        r=N.new('ShaderNodeMix'); r.data_type='RGBA'; r.inputs[6].default_value=(*[c*.55 for c in col],1); r.inputs[7].default_value=(*[min(1,c*1.7) for c in col],1); L.new(w.outputs[0],r.inputs[0]); L.new(r.outputs[2],b.inputs['Base Color'])
    return m
def obj(n,verts,faces,m,uv=None,smooth=False,par=None):
    me=bpy.data.meshes.new(n); me.from_pydata(verts,[],faces); me.materials.append(m)
    if uv:
        l=me.uv_layers.new()
        for p in me.polygons:
            for li in p.loop_indices: l.data[li].uv=uv[me.loops[li].vertex_index]
    for p in me.polygons: p.use_smooth=smooth
    o=bpy.data.objects.new(n,me); C.objects.link(o); o.parent=par; return o
def poly(n,pts,z0,z1,m,bev=.05,par=None):
    k=len(pts); a=sum(pts[i][0]*pts[(i+1)%k][1]-pts[(i+1)%k][0]*pts[i][1] for i in range(k)); pts=pts if a>0 else pts[::-1]
    v=[(x,y,z0) for x,y in pts]+[(x,y,z1) for x,y in pts]; o=obj(n,v,[tuple(range(k))[::-1],tuple(range(k,2*k))]+[(i,(i+1)%k,k+(i+1)%k,k+i) for i in range(k)],m,par=par)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=3; b.limit_method='ANGLE'
    return o
def gem(x,y,z,r,par=None,m=None,flat=.6):
    k=8; v=[(x+q*r*cos(i*pi/4+.39),y+q*r*sin(i*pi/4+.39),z+h) for q,h in((1,0),(.55,r*flat)) for i in range(k)]
    obj('gem',v,[tuple(range(8,16))]+[(i,(i+1)%k,8+(i+1)%k,8+i) for i in range(k)],m or GEM,par=par)
def ring(x,y,z,R,r,m,par=None):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=72,minor_segments=12,location=(x,y,z)); o=bpy.context.object; o.data.materials.append(m); o.parent=par
    for p in o.data.polygons: p.use_smooth=True
def empty(rot=(0,0,0),loc=(0,0,0),par=None):
    e=bpy.data.objects.new('e',None); C.objects.link(e); e.rotation_euler=rot; e.location=loc; e.parent=par; return e
def corners(par,x0,x1,y,z,both):        # золотые уголки, как у окон игры
    for sx in((-1,1) if both else (1,)):
        X=x1 if sx>0 else x0
        for sy in(-1,1):
            poly('c',[(X+sx*a,sy*(y+b)) for a,b in((.26,.26),(.13,-1.55),(-.2,-1.2),(-.52,-.52),(-1.2,-.2),(-1.55,.13))],z,z+.2,GOLD,.05,par); gem(X-sx*.13,sy*(y-.13),z+.16,.24,par)
def block(side,T,par,m):
    prof=lambda u: T*(1-math.exp(-u*11))*(1-.20*u**1.6)+.06; H,n=PH/2,70; xs=[side*PW*i/n for i in range(n+1)]; zs=[prof(i/n) for i in range(n+1)]
    v=[(x,y,z) for x,z in zip(xs,zs) for y in(-H,H)]; uv=[(i/n if side>0 else 1-i/n,j) for i in range(n+1) for j in(0,1)]
    top=obj('top',v,[(2*i,2*i+2,2*i+3,2*i+1) if side>0 else (2*i,2*i+1,2*i+3,2*i+2) for i in range(n)],m,uv,True,par)
    for y in(-H,H): obj('s',[(x,y,q) for x,z in zip(xs,zs) for q in(0,z)],[(2*i,2*i+2,2*i+3,2*i+1) for i in range(n)],EDGE,[(i/n*3,q) for i in range(n+1) for q in(0,zs[i]/T)],False,par)
    obj('o',[(xs[-1],-H,0),(xs[-1],H,0),(xs[-1],H,zs[-1]),(xs[-1],-H,zs[-1])],[(0,1,2,3)],EDGE,[(0,0),(3,0),(3,1),(0,1)],False,par); return top
def strip(ang,m,par=None,z=.1,n=48,L=PW):    # лист: ang(s) угол к странице вдоль листа от корешка
    x,h=0,z; v=[]; uv=[]
    for i in range(n+1):
        for j in(0,1): v.append((x,(j-.5)*PH,h)); uv.append((i/n,j))
        a=rad(ang((i+.5)/n)); x+=cos(a)*L/n; h+=sin(a)*L/n
    return obj('sheet',v,[(2*i,2*i+2,2*i+3,2*i+1) for i in range(n)],m,uv,True,par)
def light(kind,loc,e,size,col,look=(0,0,0),par=None):
    l=bpy.data.lights.new('l',kind); l.energy=e; l.color=col
    if kind=='AREA': l.size=size
    else: l.shadow_soft_size=size
    o=bpy.data.objects.new('l',l); C.objects.link(o); o.location=loc; o.rotation_euler=(Vector(look)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); o.parent=par; return o
def lights(k=1):
    light('AREA',(0,2,34),5200*k,34,(1,.87,.70)); light('AREA',(-9,9,16),1050*k,7,(1,.9,.76)); light('AREA',(11,-6,14),560*k,8,(.62,.68,1)); light('AREA',(0,14,5),420*k,6,(1,.72,.42))
def cover(par,z):                        # кольцо призыва на обложке: круг, восемь прямых лучей, камень
    ring(0,0,z,2.25,.09,GOLD,par); ring(0,0,z,1.72,.05,GOLD,par)
    for i in range(8):
        a=i*pi/4; L,d=(2.95,.2) if i%2==0 else (1.6,.14); c,s=cos(a),sin(a); poly('ray',[(c*.55-s*d,s*.55+c*d),(c*L,s*L),(c*.55+s*d,s*.55-c*d),(c*.2,s*.2)],z-.05,z+.09,GOLD,.03,par)
        a+=pi/8; gem(1.98*cos(a),1.98*sin(a),z+.02,.13,par,GLOW)
    ring(0,0,z+.08,.62,.09,GOLD,par); gem(0,0,z+.06,.56,par,GLOW,.7)
def tab(y,on,par,slide=1):
    x0,x1,h=PW-.6,PW+.3+(1.95+(.22 if on else 0))*slide,.7
    q=lambda g:[(x0,y-h-g),(x1-.28,y-h-g),(x1+g,y-h+.28-g*.4),(x1+g,y+h-.28+g*.4),(x1-.28,y+h+g),(x0,y+h+g)]
    poly('tabg',q(.07),-.16,-.02,GOLD,.03,par); poly('tab',q(0),-.1,.06,mat('t',(.40,.19,.03) if on else (.045,.042,.11),.55,0,0,None,.25,7),.03,par)
def book(alpha=0,rx=0,ry=0,shut=0,on=False,slide=1,sheets=()):
    # alpha: на сколько левая обложка поднята над разворотом, 180 закрыта. shut: 1 середина кадра у закрытой книги, 0 у разворота
    r=empty((rad(rx),rad(ry),0)); m=Vector((BW/2,0,HINGE)); r.location=(Vector((.86,0,0))-r.rotation_euler.to_matrix()@m)*shut; h=empty((0,rad(alpha),0),(0,0,HINGE),r); l=empty(loc=(0,0,-HINGE),par=h); board=lambda s:[(s*.12,-BH),(s*BW,-BH),(s*BW,BH),(s*.12,BH)]
    for s,p,m in((-1,l,PL),(1,r,PR)): poly('board',board(s),-.28,0,LEA,.09,p); block(s,.85,p,m)
    corners(r,0,BW,BH,0,False); corners(empty((0,0,pi),par=l),0,BW,BH,0,False)
    if alpha:
        f=empty((0,pi,0),(-BW/2-.06,0,0),l); X=BW/2-.06; corners(f,-X,X,BH,.28,True); cover(f,.32); a,b=X-.3,BH-.3
        for u in(-1,1): poly('ln',[(-a+1.5,u*b-.045),(a-1.5,u*b-.045),(a-1.5,u*b+.045),(-a+1.5,u*b+.045)],.25,.33,GOLD,.02,f); poly('ln',[(u*a-.045,-b+1.5),(u*a+.045,-b+1.5),(u*a+.045,b-1.5),(u*a-.045,b-1.5)],.25,.33,GOLD,.02,f)
    A=rad(alpha); p0=Vector((.16,0,-.16)); p1=Vector((-.16*cos(A)+(-.16-HINGE)*sin(A),0,.16*sin(A)+(-.16-HINGE)*cos(A)+HINGE)); d=Vector((-sin(A/2),0,-cos(A/2)))
    def spine(y0,y1,out,m,thick):        # корешок: дуга от одной обложки до другой
        c=(p0+p1)/2+d*(.16+.75*sin(A/2)+out); q=[(1-t)**2*(p0+d*out)+2*t*(1-t)*c+t*t*(p1+d*out) for t in [i/14 for i in range(15)]]
        o=obj('sp',[(w.x,y,w.z) for w in q for y in(y0,y1)],[(2*i,2*i+2,2*i+3,2*i+1) for i in range(14)],m,None,True,r); b=o.modifiers.new('s','SOLIDIFY'); b.thickness=thick; b.offset=0
    spine(-4.02,4.02,0,LEA2,.2)
    for y in(-3.95,3.95):
        if alpha<30: poly('cap',[(-.62,y-.17),(.62,y-.17),(.62,y+.17),(-.62,y+.17)],-.35,.42,GOLD,.08,r); gem(0,y,.42,.2,r)
        else: spine(y-.17,y+.17,.1,GOLD,.12)
    if alpha>30:
        for y in(-1.4,1.4): spine(y-.14,y+.14,.1,GOLD,.1)
    for y in TABS: tab(y,on,r,slide)
    for g in sheets: strip(g,SHEET,r,.96)
    return r
def shoot(name,w,h,pct,spp):
    cam.lens=55.6*1280/w; S.render.engine='CYCLES'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.cycles.max_bounces=6; S.render.film_transparent=True
    S.view_settings.view_transform='Standard'; S.view_settings.look='None'; S.view_settings.exposure=-.1; R=S.render
    R.resolution_x,R.resolution_y,R.resolution_percentage=w,h,pct; R.image_settings.file_format='PNG'; R.image_settings.color_mode='RGBA'; R.filepath=OUT+name+'.png'; bpy.ops.render.render(write_still=True)
ease=lambda t:t*t*(3-2*t); mix=lambda a,b,t:a+(b-a)*t
FLY,OPEN,TURN=9,12,12; W2,H2=int(1280*WIDE)//2*2,int(680*WIDE)//2*2; jobs={}
def still(on):
    fresh(); book(on=on); lights(); shoot('on' if on else 'spread',1280,680,160,96)
def wax():
    fresh(); lights(); light('AREA',(-4,6,14),500,5,(1,.9,.8)); r=[1.2+.09*sin(k*2.1)+.06*sin(k*5.3+1) for k in range(40)]; poly('wax',[(.86+r[k]*cos(k*pi/20),r[k]*sin(k*pi/20)) for k in range(40)],-.2,.32,WAX,.18); ring(.86,0,.34,.84,.07,WAX)
    for a in(pi/4,-pi/4): c,s=cos(a),sin(a); poly('x',[(.86+c*p-s*q,s*p+c*q) for p,q in((-.54,-.11),(.54,-.11),(.54,.11),(-.54,.11))],.3,.48,mat('x',(.95,.62,.4),.4),.06)
    shoot('seal',1280,680,100,96)
def fly(k):
    fresh(); q=k/(FLY-1); rx,ry=mix(-72,-26,ease(q)),mix(-38,20,ease(q)); r=book(180,rx,ry,1,slide=0); gleam(r,1); lights(.95); shoot('f%02d'%k,W2,H2,60,40)
def gleam(r,k):                          # отсвет, который бежит по золоту, пока книга поворачивается
    n=r.rotation_euler.to_matrix()@Vector((0,0,1)); v=Vector((0,0,1)); light('AREA',tuple((2*n.dot(v)*n-v)*20),900*k,15,(1,.84,.62))
def unfold(k):
    fresh(); p=(k+1)/(OPEN+1); e=ease(p); one=lambda i:(lambda s:max(0,min(180*e-5-i,180*ease(min(1,max(0,p*1.75-.12-i*.09-.35*s))))))   # лист не обгоняет обложку
    r=book(180*(1-e),-26*(1-e),20*(1-e),1-e,slide=max(0,p*4-3),sheets=[one(i) for i in range(6)]); b=sin(pi*min(1,p*1.08))**.8; gleam(r,(1-e)); lights(1-.35*b)
    for y in(-2.4,0,2.4): light('POINT',(0,y,1.9),620*b,.5,(1,.66,.28),par=r)
    shoot('f%02d'%(FLY+k),W2,H2,60,40)
def turn(k):
    fresh(); t=(k+1)/(TURN+1); r=empty()
    for s in(-1,1): block(s,.85,r,PL if s<0 else PR).is_shadow_catcher=True
    strip(lambda s:180*ease(min(1,max(0,t*1.6-.6*s))),SHEET,r,.95); lights(); shoot('t%02d'%k,W2,H2,60,40)
jobs.update(spread=lambda:still(False),on=lambda:still(True),seal=wax); jobs.update({'f%02d'%k:(lambda k=k:fly(k)) for k in range(FLY)}); jobs.update({'f%02d'%(FLY+k):(lambda k=k:unfold(k)) for k in range(OPEN)}); jobs.update({'t%02d'%k:(lambda k=k:turn(k)) for k in range(TURN)})
if __name__=='__main__':
    for n in only or jobs: jobs[n]()

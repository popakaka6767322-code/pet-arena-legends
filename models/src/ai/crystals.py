# crystals.py [Существо...]: где на теле пробуждённого растут кристаллы -> shared/Crystals.luau
import bpy,sys,os,re,math,numpy as np; from mathutils import Vector; from mathutils.bvhtree import BVHTree
S='/tmp/claude-0/s/360014489529/scratchpad/'; G=os.environ.get('GAME','/home/user/pet-arena-legends')+'/src/shared/'
FILES=dict(l.split() for l in open(S+'ai/names.txt'))
HOME=re.compile(r'^(Spine|Chest|Scap[LR]|Clav[LR]|Arm[LR]|Hips|Neck|S[1-7]|N[1-4]|Tail1|BUp[LR])$'); COUNT=9
def spots(sp):
    n=FILES[sp]; t=open(f'{G}Creatures/{sp}.luau').read(); hg=float(re.search(r'height = ([\d.]+)',t)[1]); bones=re.findall(r'\{ "(\w+)", (\d+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}',t); I={b[0]:k+1 for k,b in enumerate(bones)}
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(f'{S}hq/{n}_rigged.blend') as (a,b): b.objects=a.objects
    ob=[o for o in b.objects if o]; rig=next(o for o in ob if o.type=='ARMATURE'); parts=[o for o in ob if o.type=='MESH' and (o.parent==rig or any(m.type=='ARMATURE' for m in o.modifiers))]
    V=[];F=[];B=[];k=0
    for o in parts:
        me=o.data; v=np.array([o.matrix_world@x.co for x in me.vertices]); g=[x.name for x in o.vertex_groups]; V.append(v); F+=[[q+k for q in p.vertices] for p in me.polygons]; B+=[g[max(x.groups,key=lambda e:e.weight).group] if len(x.groups) else '' for x in me.vertices]; k+=len(v)
    V=np.concatenate(V)*(hg/max(v[:,2].max() for v in V)); V=V@np.array([[-1,0,0],[0,0,1],[0,1,0.]])    # игровые оси: y вверх, морда в -z
    tree=BVHTree.FromPolygons([tuple(x) for x in V],F); P=[];N=[];Q=[]; biped='ClavL' in I or 'ArmL' in I
    for f in F:
        b_=B[f[0]]
        if not HOME.match(b_) or biped and b_[:3] in('BUp','Hip'): continue
        a=V[f]; c=a.mean(0); m=np.cross(a[1]-a[0],a[2]-a[0]); l=np.linalg.norm(m)
        if l<1e-9: continue
        P.append(c); N.append(m/l); Q.append(b_)
    P=np.array(P); N=np.array(N); Q=np.array(Q)
    if np.mean(np.einsum('ij,ij->i',N,P-P.mean(0)))<0: N=-N
    # средняя нормаль вокруг точки: пластины не должны разворачивать кристалл вбок
    M=np.array([N[((P-p)**2).sum(1)<(hg*.07)**2].mean(0) for p in P]); M/=np.linalg.norm(M,axis=1)[:,None]+1e-9
    tall=(P[:,1]-P[:,1].min())/max(np.ptp(P[:,1]),.1); out=np.clip(P[:,0]/(hg*.12),-1,1)      # out: насколько вбок от середины тела
    if biped: D=M+np.c_[out*.3,np.full(len(P),.7),np.full(len(P),.2)]; score=M[:,1]*.8+M[:,2]*.35+.35*M[:,0]*out+.3*abs(out)+.9*tall      # двуногим на верх плеч: в бою их видно спереди
    else: D=M+np.array([0,.45,.25]); score=M[:,1]+M[:,2]*.15+.6*tall
    D/=np.linalg.norm(D,axis=1)[:,None]
    # крылья, плащи и рога не должны протыкаться
    order=np.argsort(-score); free=[]
    for j in order[:4000]:
        if score[j]<.55: break
        if biped and M[j,2]<-.3: continue      # не из груди и не перед лицом
        o=Vector(P[j]+D[j]*hg*.03)
        if tree.ray_cast(o,Vector(D[j]),hg*.22)[0] is None: free.append(j)
    if len(free)<COUNT: free=list(order[:400]); print('тесно',sp)
    free=np.array(free); got=[free[0]]
    while len(got)<COUNT:      # каждый следующий подальше от прежних, но на хорошем месте
        d=np.min(np.linalg.norm(P[free][:,None]-P[got][None],axis=2),1); w=np.minimum(d,hg*.3)/(hg*.3)*1.6+score[free]*.8; w[d<hg*.09]=-9; got.append(free[int(np.argmax(w))])
    body=P[[bool(re.match('Chest|Spine|S[1-7]|N',q)) for q in Q]]; wide=min(1.1,max(.6,np.ptp(np.percentile(body[:,0],[4,96]))/(hg*.26)))    # худым кристаллы мельче
    print(sp,round(wide,2)); out=[]
    for r,j in enumerate(got):
        size=((1.2,1.05,.8,.7,.85,.6,.7,.6,.5) if biped else (1.15,.8,.95,.62,.85,.55,.7,.6,.5))[r]*wide*(.72 if biped and Q[j][:3]=='Arm' else 1); b_=Q[j]; out.append((I[b_],*(P[j]-D[j]*hg*.02*size),*D[j],size))
    return out
if __name__=='__main__':
    L=[]
    for sp in sorted(sys.argv[1:] or [f[:-5] for f in os.listdir(G+'Creatures')]):
        r=spots(sp); L.append('\t%s = {\n%s\t},\n'%(sp,''.join('\t\t{ %d, %s },\n'%(q[0],', '.join(('%.2f'%x).rstrip('0').rstrip('.').replace('-0','-0') for x in q[1:])) for q in r)))
    open(os.environ['OUT'],'w').write('-- Собрано models/src/ai/crystals.py, руками не менять.\n-- Кристаллы пробуждённых: номер кости, место на теле, куда смотрит, размер. Первые четыре растут с первого пробуждения.\nreturn {\n'+''.join(L)+'}\n')

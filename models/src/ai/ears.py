# ears.py папка_src/shared: убирает рывки ушей в стойке из готовых движений, остальные кости и движения не трогает.
# Нужен, когда под рукой нет исходных моделей для полной пересборки. При пересборке рывков уже нет: см. idle в wolfmoves.py.
import base64,glob,math,os,re,struct,sys
ROOT=sys.argv[1]; FAST=4.; WIDE=3   # рывок: быстрее стольких градусов за кадр; кадров запаса с каждой стороны
dot=lambda a,b: sum(x*y for x,y in zip(a,b))
unit=lambda q: [v/math.sqrt(dot(q,q)) for v in q]
angle=lambda a,b: 2*math.degrees(math.acos(min(1,abs(dot(unit(a),unit(b))))))
def slerp(a,b,k):
    a,b=unit(a),unit(b); d=dot(a,b)
    if d<0: b,d=[-v for v in b],-d
    if d>.99999: return unit([x+(y-x)*k for x,y in zip(a,b)])
    w=math.acos(d); return [(math.sin((1-k)*w)*x+math.sin(k*w)*y)/math.sin(w) for x,y in zip(a,b)]
for path in sorted(glob.glob(f'{ROOT}/Moves/*.luau')):
    name=os.path.basename(path)[:-5]; text=open(path,encoding='utf-8',newline='').read(); body=open(f'{ROOT}/Creatures/{name}.luau',encoding='utf-8').read()
    bones=re.findall(r'\{ "(\w+)", \d+, ',body[:body.index('meshes')]); ears=[i for i,b in enumerate(bones) if b.startswith('Ear')]
    idle=re.search(r'(Idle = \{ seconds = [\d.]+, frames = (\d+), data = ")([^"]*)"',text)
    if not ears or not idle: continue
    n=int(idle[2]); data=bytearray(base64.b64decode(idle[3])); at=lambda f,b: (f*len(bones)+b)*8; done=[]
    for b in ears:
        q=[struct.unpack_from('<4h',data,at(f,b)) for f in range(n)]; hot=[f for f in range(n-1) if angle(q[f],q[f+1])>FAST]; runs=[]
        for f in hot:
            if runs and f-runs[-1][1]<=WIDE: runs[-1][1]=f+1
            else: runs.append([f,f+1])
        for a,z in runs:
            a,z=max(0,a-1),min(n-1,z+WIDE)
            for f in range(a+1,z):
                k=(f-a)/(z-a); r=slerp(q[a],q[z],k*k*(3-2*k)); r=[-v for v in r] if dot(r,q[a])<0 else r
                struct.pack_into('<4h',data,at(f,b),*[max(-32767,min(32767,round(v*32767))) for v in r])
            done.append(f'{bones[b]} {a}-{z}')
    if done:
        open(path,'w',encoding='utf-8',newline='').write(text[:idle.start(3)]+base64.b64encode(data).decode()+text[idle.end(3):]); print(name,', '.join(done))

# Общее для существ и построек: упаковка сетки в текст и запасная фигура из шаров и блоков.
import base64,zstandard,numpy as np
from scipy.cluster.vq import kmeans2
C=np.array([[-1,0,0],[0,0,1],[0,1,0.]])        # Blender: морда к -Y, верх Z. Roblox: морда к -Z, верх Y
def b64(*x): return base64.b64encode(b''.join(x)).decode()
def mesh(name,L):
    V=np.concatenate([p['V'] for p in L]); o=np.cumsum([0]+[len(p['V']) for p in L]); F=np.concatenate([p['F']+b for p,b in zip(L,o)]); c=(V.min(0)+V.max(0))/2; K=np.concatenate([p['K'] for p in L]); glow=L[0]['glow']
    q=np.concatenate([np.maximum(np.round(p['w']*255),0) for p in L]).astype(int); q[:,0]+=255-q.sum(1)
    flat=sum(len(p['F']) for p in L if not p['flat'])   # с этого треугольника грани плоские
    col=K[np.unique(F[:])].mean(0); assert len(V)<65536 and np.abs(V-c).max()<16
    if 'uv' in L[0]:     # с текстурой: ещё места углов на картинке, всё вместе сжато
        u,ix=np.unique(np.round(np.clip(np.concatenate([p['uv'] for p in L]),0,1)*4096).astype(int),axis=0,return_inverse=True); ix=ix.ravel(); _,first=np.unique(ix,return_index=True); o_=np.argsort(first); r=np.empty(len(o_),int); r[o_]=np.arange(len(o_)); u=u[o_]; ix=r[ix]; assert len(u)<65536
        planes=lambda x: (x:=np.asarray(x)&65535,(x&255).astype('u1').T.tobytes()+(x>>8).astype('u1').T.tobytes())[1]   # сперва все младшие байты, потом старшие, по столбцам
        step=lambda x: np.diff(np.asarray(x).astype(int),axis=0,prepend=0); new=lambda x: np.maximum.accumulate(np.r_[-1,x])[:-1]+1-x      # места: разница с соседом; номера: насколько меньше следующего нового
        w=np.round(q/255*16).astype(int); w[:,0]+=16-w.sum(1); k=np.where(w>0,np.concatenate([p['k'] for p in L]),0)   # веса костей шагом 1/16
        raw=zstandard.ZstdCompressor(level=22).compress(b''.join([planes(step(np.round((V-c)*500))),planes(step(u)),planes(new(F.ravel())[:,None]),planes(new(ix)[:,None]),k.astype('u1').T.tobytes(),w.astype('u1').T.tobytes()]))
        return dict(name=name,glow=bool(glow),color='%02X%02X%02X'%tuple(int(x*255) for x in col),center=[round(float(x),4) for x in c],size=[round(float(x),4) for x in np.ptp(V,0)],verts=len(V),tris=len(F),flat=flat,corners=len(u),data=b64(raw))
    return dict(name=name,glow=bool(glow),color='%02X%02X%02X'%tuple(int(x*255) for x in col),center=[round(float(x),4) for x in c],size=[round(float(x),4) for x in np.ptp(V,0)],verts=len(V),tris=len(F),flat=flat,
        data=b64(np.round((V-c)*2000).astype('<i2').tobytes(),np.round(np.clip(K,0,1)*255).astype('u1').tobytes(),np.concatenate([p['k'] for p in L]).astype('u1').tobytes(),q.astype('u1').tobytes(),F.astype('<u2').tobytes()))
def quat(R): from mathutils import Matrix; q=Matrix(R).to_quaternion(); return [q.x,q.y,q.z,q.w]
def shapes(P,H,area=1.1,most=5):
    R=np.random.default_rng(1); S=[]
    for p in P:
        c=p['V'][p['F']]; ar=np.linalg.norm(np.cross(c[:,1]-c[:,0],c[:,2]-c[:,0]),axis=1)/2; mid=c.mean(1); kc=p['K'][p['F']].mean(1); own=p['k'][:,0][p['F'][:,0]]
        q=np.arange(len(p['V'])); e=np.concatenate([p['F'][:,:2],p['F'][:,1:]])
        while True:                                   # отдельные кусочки сетки: листья, бутоны, глаза
            z=q.copy(); m=np.minimum(q[e[:,0]],q[e[:,1]]); np.minimum.at(z,e[:,0],m); np.minimum.at(z,e[:,1],m)
            if (z==q).all(): break
            q=z
        isl=q[p['F'][:,0]]
        for b in np.unique(own):
            m=own==b; A=ar[m].sum()
            if A<.05: continue
            n=int(np.clip(round(A/(area if not p['glow'] else .6)),1,most)); X=np.concatenate([mid[m],kc[m]*.5],1); idx=R.choice(m.sum(),700,p=ar[m]/A); Y=X[idx]; bits=np.unique(isl[m][idx],return_inverse=True)[1]; l=bits if 1<bits.max()+1<=14 and (p['glow'] or n<3) else kmeans2(Y,n,seed=1,minit='++')[1] if n>1 else np.zeros(700,int)
            for j in np.unique(l):
                y=Y[l==j]
                if len(y)<4: continue
                ce=y[:,:3].mean(0); u,sv,vt=np.linalg.svd(y[:,:3]-ce,full_matrices=False); vt[2]=np.cross(vt[0],vt[1]); z=(y[:,:3]-ce)@vt.T; lo,hi=np.percentile(z,4,0),np.percentile(z,96,0); ce=ce+vt.T@((lo+hi)/2); d=np.maximum((hi-lo)*1.12,.12)
                S.append([int(b),bool(p['glow']),bool(p['flat']),'%02X%02X%02X'%tuple(int(v) for v in np.clip(y[:,3:].mean(0)*2*255,0,255))]+[round(float(v),3) for v in (*(ce-H[b]),*quat(vt.T),*d)])
    return S
def lua(x):
    if isinstance(x,bool): return 'true' if x else 'false'
    if isinstance(x,(int,float)): return repr(x)
    if isinstance(x,str): return '"'+x+'"'
    if isinstance(x,dict): return '{ '+', '.join(f'{k} = {lua(v)}' for k,v in x.items())+' }'
    return '{ '+', '.join(lua(v) for v in x)+' }'

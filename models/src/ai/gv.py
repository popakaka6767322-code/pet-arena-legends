# gv.py имя... : крупно спереди и слева в клетках (рост = 10), чтобы ставить суставы; модель целиком с её текстурой, 2 вида (грубый просмотр: цвет картинки в середине треугольника, мелкие треугольники)
import sys; from look import *; from aikit import pick
for n in sys.argv[1:]:
    V,F,U,N,I=load(f'glb/{n}.glb'); k_=10/np.ptp(V[:,2]); V=(V-[0,0,V[:,2].min()])*k_; T=V[F]; a=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1); print(n,'треугольников',len(F),{k:np.asarray(i).shape for k,i in I.items()},'размер',np.ptp(V,axis=0).round(2))
    P,Ff,Cc=[],[],[]; m=np.clip(np.ceil(np.sqrt(a/a.sum()*4e5)),1,60).astype(int)      # режем большие треугольники, чтобы текстура была видна
    for k in np.unique(m):
        t=np.nonzero(m==k)[0]; g=[(i,j) for i in range(k+1) for j in range(k+1-i)]; ix={q:s for s,q in enumerate(g)}; B=np.array([(1-(i+j)/k,i/k,j/k) for i,j in g]); f=[(ix[i,j],ix[i+1,j],ix[i,j+1]) for i in range(k) for j in range(k-i)]+[(ix[i+1,j],ix[i+1,j+1],ix[i,j+1]) for i in range(k) for j in range(k-i-1)]; f=np.array(f)
        p=np.einsum('gb,tbx->tgx',B,V[F[t]]); u=np.einsum('gb,tbx->tgx',B,U[F[t]]); o=sum(map(len,P)); c=u[:,f].mean(2).reshape(-1,2); P.append(p.reshape(-1,3)); Ff.append((f[None]+np.arange(len(t))[:,None,None]*len(g)+o).reshape(-1,3)); Cc.append(pick(np.asarray(I['color'],np.float32)/255,c)[:,:3])
    views(np.concatenate(P),np.concatenate(Ff),np.concatenate(Cc),f'view/g_{n}.png',S=780,names=('спереди','слева'))

# Выкройка: делим сетку на куски, внутри которых поверхность смотрит примерно в одну сторону
import numpy as np,heapq
def charts(V,F,limit=.7,most=220,rounds=5,weld=None):
    P=V if weld is None else V; n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); a=np.linalg.norm(n,axis=1); n/=np.maximum(a,1e-12)[:,None]; c=P[F].mean(1); k=len(F)
    E={}; adj=[[] for _ in range(k)]
    for f,t in enumerate(F.tolist()):
        for i in range(3):
            e=(min(t[i],t[(i+1)%3]),max(t[i],t[(i+1)%3])); g=E.setdefault(e,[]); 
            for q in g: adj[f].append(q); adj[q].append(f)
            g.append(f)
    comp=np.full(k,-1); m=0
    for f in range(k):
        if comp[f]<0:
            st=[f]; comp[f]=m
            while st:
                for q in adj[st.pop()]:
                    if comp[q]<0: comp[q]=m; st.append(q)
            m+=1
    seeds=[int(np.nonzero(comp==i)[0][0]) for i in range(m)]; size=np.sqrt(a.sum()/2)
    def grow(seeds,N):
        own=np.full(k,-1); cost=np.full(k,9e9); h=[]
        for i,s in enumerate(seeds): heapq.heappush(h,(0.,s,i))
        while h:
            d,f,i=heapq.heappop(h)
            if own[f]>=0: continue
            own[f]=i; cost[f]=d
            for q in adj[f]:
                if own[q]<0: heapq.heappush(h,(max(d,0)+(1-n[q]@N[i])**2*.6+.15*np.linalg.norm(c[q]-c[f])/size,q,i))
        return own
    while True:
        N=[n[s] for s in seeds]
        for _ in range(rounds):
            own=grow(seeds,N); N=[]; S=[]
            for i in range(len(seeds)):
                q=np.nonzero(own==i)[0]
                if a[q].sum()<=0: N.append(n[seeds[i]]); S.append(seeds[i]); continue
                v=(n[q]*a[q,None]).sum(0); v=v/max(np.linalg.norm(v),1e-9); N.append(v); S.append(int(q[np.argmin((1-n[q]@v)+.6*np.linalg.norm(c[q]-np.average(c[q],axis=0,weights=a[q]+1e-9),axis=1)/size)]))
            seeds=S
        bad=1-(n*np.array(N)[own]).sum(1); new=[]
        for i in range(len(seeds)):   # кусок загибается: добавляем ещё один там, где хуже всего
            q=np.nonzero((own==i)&(bad>limit))[0]
            if len(q) and a[q].sum()>.004*a.sum()/10: new.append(int(q[np.argmax(bad[q])]))
        if not new or len(seeds)>=most: return own
        seeds=seeds+new[:most-len(seeds)]

# nearcam.py film.json: какие детали закрывают камеру (видимый угол больше 25 градусов и ближе 14)
import json,math,sys
for name in sys.argv[1:]:
    d=json.load(open(name)); worst={}
    for i,f in enumerate(d['frames']):
        c=f['cam'][0]; look=(-c[5],-c[8],-c[11])
        for p in f['parts']:
            if p[4] is not None and p[4]>0.7: continue
            dx=[p[2][j]-c[j] for j in range(3)]; dist=math.hypot(*dx); ahead=sum(a*b for a,b in zip(dx,look))
            big=max(p[1]); 
            if ahead>0.5*big*0 and dist<14 and ahead/max(dist,.01)>0.75 and big/dist>0.45:
                k=p[0]; w=worst.setdefault(k,[0,0,0,0]); w[0]+=1
                if big/dist>w[1]: w[1:]=[round(big/dist,2),i,round(dist,1)]
    print(name,worst)

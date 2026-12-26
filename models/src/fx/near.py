# near.py имя... : какие мелкие детали слишком крупно закрывают камеру (доля ширины кадра > .3)
import json,math,sys,collections
BIG=('FxAurora','FxVortex','FxCave','FxHeaven','FxNight','FxSky','FxWave','FxPool','FxCrack','FxPuddle','FxFissure','FxPit','FxJaw','FxChin','FxIce','FxFunnel','FxCore','FxTendril','FxHalo','FxIris','FxLid','FxRift','FxCrater','FxRay','FxLance')
for n in sys.argv[1:]:
    D=json.load(open(f'film_{n}.json')); out=collections.defaultdict(list)
    for k,f in enumerate(D['frames']):
        if not isinstance(f['cam'][0],list): continue
        c,fov=f['cam']; h=math.tan(math.radians(fov)/2)
        for i,q in enumerate(f['parts']):
            if q[0].startswith(BIG): continue
            d=[q[2][a]-c[a] for a in range(3)]; z=-sum(d[a]*(c[5],c[8],c[11])[a] for a in range(3)); x=sum(d[a]*(c[3],c[6],c[9])[a] for a in range(3)); y=sum(d[a]*(c[4],c[7],c[10])[a] for a in range(3)); s=max(q[1])
            if z>-s/2:
                z=max(z,.3); w=s/(2*h*z*1.78)
                if w>.3 and abs(x/z)<h*1.78*(1+w) and abs(y/z)<h*(1+w*1.78): out[k].append((q[0],round(w,2)))
    print(n); [print('  ',k,f"{D['frames'][k]['t']-.35:.2f}",sorted(v,key=lambda a:-a[1])[:4]) for k,v in sorted(out.items())]

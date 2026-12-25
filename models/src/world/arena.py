# arena.py: арены боя из кода игры (Fight.luau) для world.py -> arena/<Локация>.json
import re,json,math,sys,os
G='/home/user/pet-arena-legends/src/'; s=open(G+'client/Fight.luau').read(); T=s[s.index('local THEMES = {'):s.index('local stage')]
def front(sp): k=1.7 if '+3' in sp else 1; return [k*float(x) for x in re.search(r'height = ([\d.]+), front = ([\d.]+)',open(f'{G}shared/Creatures/{re.split("[+@!]",sp)[0]}.luau').read()).groups()]
def make(loc,a,b):
    m=re.search(r'\n\t'+loc+r' = (\{.*?\n\t\}|\{[^\n]*\}),\n',T,re.S)[1]; kinds=re.findall(r'"(\w+)"',m); mat=re.search(r'Material\.(\w+)',m)[1]
    floor=re.findall(r'"(\w+)"',m[m.index('Color3'):]); kinds=kinds[:-len(floor)]; floor='SqA' if len(floor)>1 else floor[0]; step=.5; R=54; n=int(2*R/step)+1; h=[]; g=[]
    for j in range(n):
        for i in range(n): r=math.hypot(i*step-R,j*step-R); h.append(-.3 if r<48 else -30); g.append(1 if r<48 else 2)
    props=[['Seal'+floor,0,.25,0,math.pi,1,'']]+[['Floor'+floor,0,.25,0,q*math.pi/2,1,''] for q in range(1,5)]
    for row,cnt in ((1,11),(2,12)):
        for i in range(1,cnt+1): A=math.pi*(i-row/2)/11; r=(30 if row==1 else 40)+3*(i%2); props.append([kinds[i*row%len(kinds)],math.cos(A)*r*1.08,-.4+.25,-math.sin(A)*r,A*2+row,1,''])
    pets=[]; H=5; W=10; gap=lambda f: max(7,f+3.5)
    for side,sp in ((-1,a),(1,b)): hg,f=front(sp); H=max(H,hg); W=max(W,gap(f)+max(3,f*.7)); x=side*gap(f); pets.append([sp,x,0,0,math.atan2(x,-3),1])
    json.dump(dict(n=n,step=step,reach=R,h=h,m=g,names=[mat,'Rock'],props=props,pets=pets,lamp=[0,15,17],water=-400,sea='Water'),open(os.environ.get('OUT',f'arena/{loc}.json'),'w')); asp=float(os.environ.get('ASPECT',16/9)); t=math.tan(math.radians(27.5)); d=2+max(14,H*.96/t,W/(.9*t*asp)); lens=18/(t*asp) if asp>1 else 18/t
    return f'0,{H*.4+d*.3+(.3 if d<47.5 else 30):.2f},{d:.2f}>0,{H*.4+.3:.2f},0@{lens:.2f}'
if __name__=='__main__': print(make(*sys.argv[1:4]))

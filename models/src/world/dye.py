# dye.py Откуда Куда dark mid light glow keep: перекрашивает картинку предмета так же, как Skin.luau, для пробы вида
import sys,re,shutil,numpy as np; from PIL import Image
a,b,dark,mid,light,glow,keep=sys.argv[1:]; keep=float(keep); H=lambda s: np.array([int(s[i:i+2],16) for i in (0,2,4)],float)/255; D,M,L,G=map(H,(dark,mid,light,glow)); T='hq/tex/xp_'
middle=float(re.search(r'middle = ([\d.]+)',open(f'/home/user/pet-arena-legends/src/shared/Props/{a}.luau').read())[1])
l=np.arange(256)/255; lv=np.clip((l+middle)/2/middle-.5,0,1)[:,None]; skin=np.where(lv<.5,D+(M-D)*lv*2,M+(L-M)*(lv*2-1)); q=l[:,None]; hot=np.where(q<.5,G*(.3+q*1.4),G+(1-G)*(q-.5))
c=np.asarray(Image.open(f'{T}{a}2_color.png').convert('RGB'),float)/255; g=np.asarray(Image.open(f'{T}{a}2_glow.png').convert('L').resize(c.shape[1::-1]),float); k=(c@[.299,.587,.114]*255).astype(int); f=np.minimum(g/170,1)[...,None]
n=skin[k]*(1-f)+hot[k]*f; n+=(c-n)*keep
for m in ('normal','glow','rough','metal','ao'): shutil.copy(f'{T}{a}2_{m}.png',f'{T}{b}2_{m}.png')
Image.fromarray((np.clip(n,0,1)*255).round().astype('u1')).save(f'{T}{b}2_color.png'); shutil.copy(f'hq/xp_{a}2_low.blend',f'hq/xp_{b}2_low.blend'); print(b,middle)

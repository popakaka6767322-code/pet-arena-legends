# вырезает 16 значков: фон ровный тёмный, поэтому прозрачность по расстоянию до фона с заливкой от края
import numpy as np
from PIL import Image
from scipy import ndimage as nd
S='/tmp/claude-0/s/360014489529/scratchpad/gui/art/'
im=np.asarray(Image.open(S+'icons.png').convert('RGB')).astype(float)
names=['claw','book','scroll','pouch','swords','coin','Fire','Water','Air','Earth','Light','Shadow','trap','flask','horn','skull']
bg=nd.median_filter(np.stack([np.full(im.shape[:2],c) for c in np.median(im[:20].reshape(-1,3),0)],-1),1)
d=np.abs(im-bg).max(-1)
out=[]
for i,n in enumerate(names):
    y,x=i//4*256,i%4*256
    c=im[y:y+256,x:x+256]; e=d[y:y+256,x:x+256]
    near=e<9                                   # похоже на фон
    lab,_=nd.label(near); edge=set(np.unique(np.r_[lab[0],lab[-1],lab[:,0],lab[:,-1]]))-{0}
    outside=np.isin(lab,list(edge))
    body=nd.binary_opening(~outside,iterations=1)
    lab,k=nd.label(body); size=nd.sum(body,lab,range(1,k+1)); body=np.isin(lab,[j+1 for j in range(k) if size[j]>60])
    body=nd.binary_dilation(body,iterations=2)      # тёмный контур вокруг, чтобы значок читался на светлом
    a=np.clip(nd.gaussian_filter(body.astype(float),.8)*1.6-.3,0,1)
    ys,xs=np.where(a>.02); cy,cx=(ys.min()+ys.max())/2,(xs.min()+xs.max())/2; r=max(np.ptp(ys),np.ptp(xs))/2+3
    rgba=np.dstack([c,a*255]).clip(0,255).astype('uint8')
    big=Image.new('RGBA',(400,400)); big.paste(Image.fromarray(rgba),(72,72))
    big.crop((int(72+cx-r),int(72+cy-r),int(72+cx+r),int(72+cy+r))).resize((128,128),Image.LANCZOS).save(S+n+'.png'); out.append(n)
sheet=Image.new('RGB',(16*70,3*70))
for k,col in enumerate([(34,30,46),(60,150,88),(226,214,190)]):
    sheet.paste(col,(0,k*70,16*70,k*70+70))
    for i,n in enumerate(out):
        t=Image.open(S+n+'.png').resize((60,60),Image.LANCZOS); sheet.paste(t,(i*70+5,k*70+5),t)
sheet.save(S+'cut.png')

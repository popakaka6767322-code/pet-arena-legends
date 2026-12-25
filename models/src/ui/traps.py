# серебряная и золотая ловушки из обычной: корпус и сердцевина перекрашиваются отдельно
import numpy as np,colorsys
from PIL import Image
A='/tmp/claude-0/s/360014489529/scratchpad/gui/art/'
im=np.asarray(Image.open(A+'trap.png').convert('RGBA')).astype(float)/255
L=(im[...,:3]*[.3,.59,.11]).sum(-1); core=np.clip((im[...,:3].max(-1)-im[...,:3].min(-1)-.32)*3,0,1)   # сердцевина цветная, корпус серый
def make(n,body,heart):
    t=np.clip(L*1.5,0,1)[...,None]; b=np.where(t<.5,np.array(body[0])+(np.array(body[1])-body[0])*t*2,np.array(body[1])+(np.array(body[2])-body[1])*(t*2-1))
    u=np.clip(L*1.25,0,1)[...,None]; h=np.where(u<.6,np.array(heart[0])*u/.6,np.array(heart[0])+(1-np.array(heart[0]))*(u-.6)/.4*.8)
    k=core[...,None]; Image.fromarray((np.dstack([b*(1-k)+h*k,im[...,3]])*255).clip(0,255).astype('u1'),'RGBA').save(A+n+'.png')
make('trapSilver',[(.06,.07,.1),(.55,.6,.68),(.97,.99,1)],[(.45,.75,1)])
make('trapGold',[(.12,.06,.02),(.78,.52,.16),(1,.93,.62)],[(1,.42,.12)])
o=Image.new('RGB',(400,130),(33,35,54))
for i,n in enumerate(['trap','trapSilver','trapGold']): t=Image.open(A+n+'.png').convert('RGBA'); o.paste(t,(i*130,0),t)
o.save(A+'traps.png')

# Сжатие текстур для игры: блоки 8×8, косинусное преобразование, частоты раздельно, сверху zstd. Разжимает src/client/Skin.luau
import numpy as np,zstandard
from scipy.fft import dctn,idctn
ZZ=[]
for d in range(15):
    for t in range(max(0,d-7),min(7,d)+1): r,c=(d-t,t) if d%2 else (t,d-t); ZZ.append(r*8+c)
def steps(q): y=np.array([[1+.28*(u+v)+.045*(u*u+v*v) for u in range(8)] for v in range(8)]); y[0,0]=max(.5,8/q); return y*q   # шаг округления: чем выше частота, тем грубее
def enc(x,q,dz=.36):  # x: h×w, значения 0..255 -> байты
    h,w=x.shape; b=(x-128).reshape(h//8,8,w//8,8).transpose(0,2,1,3).reshape(-1,8,8); c=dctn(b,axes=(1,2),norm='ortho')/8; s=steps(q); k=c/s; k=np.sign(k)*np.floor(np.abs(k)+np.where(np.arange(64).reshape(8,8)>0,1-.5-dz*.4,.5)); k=np.clip(k,-127,127).reshape(-1,64)[:,ZZ]
    n=np.where(k.any(1),64-np.argmax(k[:,::-1]!=0,1),0); return n.astype('u1'),k.astype('i1')
def dec(n,k,q,h,w):
    c=np.zeros((len(k),64)); c[:,ZZ]=k; c=c.reshape(-1,8,8)*steps(q)*8; return np.clip(idctn(c,axes=(1,2),norm='ortho')+128,0,255).reshape(h//8,w//8,8,8).transpose(0,2,1,3).reshape(h,w)
def pack(L):   # L: список каналов (n,k)
    return zstandard.ZstdCompressor(level=22).compress(b''.join(n.tobytes()+b''.join(k[:,i].tobytes() for i in range(k.shape[1]) if i<n.max()) for n,k in L))

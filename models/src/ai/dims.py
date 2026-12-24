import sys,glob,os,numpy as np; sys.path.insert(0,'/tmp/claude-0/s/360014489529/scratchpad/ai'); from aikit import *; from glb import load
for f in sorted(glob.glob(D+'/glb/p_*.glb')):
    V=load(f)[0]; s=np.ptp(V,axis=0); print(os.path.basename(f)[2:-4],'%.2f %.2f %.2f'%tuple(s/s[2]*1),end=' | ')

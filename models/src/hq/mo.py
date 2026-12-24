# mo.py имя азимут: шесть поз в одну картинку mo_<имя>.png, чтобы увидеть, не рвётся ли модель в движении
import bpy,sys,os,shutil; from PIL import Image; sys.path.insert(0,'..')
N,az=sys.argv[1:3]; bpy.ops.wm.open_mainfile(filepath=N+'_rigged.blend'); S=[('Walk',.25),('Run',.5),('Attack',.45),('Cast',.5),('Ultimate',.5),('Faint',1)]
E={a:bpy.data.actions[a].frame_range[1] for a,_ in S}; R=[(a,int(E[a]*t)) for a,t in S]; shutil.rmtree('mo_'+N,ignore_errors=True); sys.argv=['film',N,az,'400','mo_'+N]+[f'{a}={f}' for a,f in R]; exec(open('../film.py').read())
o=Image.new('RGB',(2400,300)); [o.paste(Image.open(f'mo_{N}/{a}/{f:03d}.png').convert('RGB'),(400*i,0)) for i,(a,f) in enumerate(R)]; o.save(f'mo_{N}.png')

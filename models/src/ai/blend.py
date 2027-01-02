# blender -b файл.blend -P src/ai/blend.py -- Имя ../src/shared [какие через запятую] : новые приёмы из файла Blender ложатся рядом с девятью обычными движениями.
# Скелет в файле должен быть тот же, что у существа в игре. Движения с другими именами не трогает: ими бьёт основная игра. Второй запуск заменяет свои же приёмы.
# Если в движении есть не все кости (удар поверх бега), остальные стоят как в начале Idle: ноги им в игре ставит Creature.stride.
import bpy,sys,re,os,base64,numpy as np
NAME,DST,*ONLY=sys.argv[sys.argv.index('--')+1:]; ONLY=ONLY and ONLY[0].split(','); C=np.array([[-1,0,0],[0,0,1],[0,1,0.]])   # Blender: морда к -Y, верх Z. Игра: морда к -Z, верх Y
# приём в игре: действие в файле, с какого кадра, по какой (можно дробный), через сколько кадров запись. Кадр удара должен попасть на запись. 'Scene': движение для сценки, ложится в Moves/ИмяScene.luau
CLIPS={'RiverDrake':{'Volley':('Attack',16,96,1),'Harpoon':('B • Ice Harpoon / Rest',19,71,2),'Jet':('Cast',16,76,2),'Whirl':('Buff',17,65,2),'Flood':('Ultimate',16,80,2)},
       'StoneGolem':{'Punch1':('Punch1',1,23.08,1),'Punch2':('Punch2',1,23.08,1),'Slam':('Slam',1,32.68,1),'Fissure':('Fissure',1,53.8,1),'Idle':('Idle2',1,169,4),'Walk':('Walk',1,61,2),'Run':('Run',1,45,2),'Hit':('Hit',1,20.2,1.2),'Faint':('Faint',1,70.6,2.4),
                     'Boulder':('Boulder',1,34.6,1.2),'Tremor':('Tremor',1,39.4,1.2),'Jump':('Jump',1,29.8,1.2),'Land':('Land',1,17.8,1.2),'Dash':('Dash',1,13.48,1.04),'Quake':('Quake',1,97,1.2,'Scene'),'Seismic':('Seismic',1,226.6,1.2,'Scene')},
       'ShadowPanther':{'Idle':('Idle2',1,173.8,3.6),'Walk':('Walk',1,51,2),'Run':('Run',1,28,1),'Hit':('Hit',1,17.8,1.2),'Faint':('Faint',1,63.4,2.4),'Claw1':('Claw1',1,13.48,.96),'Claw2':('Claw2',1,13.48,.96),'Claw3':('Claw3',1,22.12,.96),'Heavy':('Heavy',1,34.6,.96),
                        'Veil':('Veil',1,29.8,.96),'Leap':('Leap',1,29.8,1.2),'Ambush':('Ambush',1,34.6,.96),'Jump':('Jump',1,30.76,1.24),'Land':('Land',1,13,1),'Dash':('Dash',1,12.52,.96),'Eclipse':('Eclipse',1,224.2,1.2,'Scene')}}[NAME]
SOFT={'Neck','Head','Jaw'}   # шею чуть вытянули вперёд: в игре кости не растягиваются, это теряем
GAIT={'ShadowPanther':(7,21),'StoneGolem':(4.5,9)}.get(NAME)   # сколько шагает за секунду при росте 1 в новых Walk и Run
body=open(f'{DST}/Creatures/{NAME}.luau',encoding='utf-8').read(); B=[(a,int(b)-1,np.array([float(x) for x in o])) for a,b,*o in re.findall(r'\{ "(\w+)", (\d+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}',body)]
move=[0]+[int(x)-1 for x in re.search(r'moving = \{([^}]*)\}',body)[1].split(',') if x.strip()]; names=[b[0] for b in B]; sc=bpy.context.scene; fps=sc.render.fps/sc.render.fps_base
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE' and set(names)<={b.name for b in o.data.bones}); home=np.array([np.linalg.inv(np.array(rig.data.bones[n].matrix_local)) for n in names])
for c in bpy.data.collections: c.hide_viewport=c.hide_viewport or c.name.startswith(('VFX','FX'))   # вода тут не нужна, а считается долго
def quat(R): from mathutils import Matrix; q=Matrix(R).to_quaternion(); return np.array([q.x,q.y,q.z,q.w])
for clip,(action,first,last,step,*kind) in CLIPS.items():
    if ONLY and clip not in ONLY: continue
    path=f"{DST}/Moves/{NAME}{''.join(kind)}.luau"; text=open(path,encoding='utf-8',newline='').read() if os.path.exists(path) else '-- Собрано models/src/ai/blend.py, руками не менять.\nreturn {\n}\n'; end='\r\n' if '\r\n' in text else '\n'; text=text.replace('\r\n','\n')
    for a in [bpy.data.actions.get('Idle'),bpy.data.actions[action]]:
        if a: rig.animation_data.action=a; rig.animation_data.action_slot=a.slots[0]; sc.frame_set(first)
    Q=[]; S=[]; back=None; worst=0; loose={}
    for f in np.linspace(first,last,round((last-first)/step)+1):
        sc.frame_set(int(f),subframe=float(f%1)); P=np.array([np.array(rig.pose.bones[n].matrix) for n in names]); W=C@(P@home)[:,:3,:3]@C.T; at=P[:,:3,3]@C.T; q=[]; s=[]
        for i,(n,p,o) in enumerate(B):
            R,x=(W[p],at[p]) if p>=0 else (np.eye(3),np.zeros(3)); q.append(quat(R.T@W[i])); off=R.T@(at[i]-x)-o
            if i in move: s.append(off)
            elif n in SOFT: loose[n]=max(loose.get(n,0),round(float(np.linalg.norm(off)),3))
            else: worst=max(worst,np.linalg.norm(off)); loose[n]=max(loose.get(n,0),round(float(np.linalg.norm(off)),3))
        q=np.array(q)
        if back is not None: q*=np.where((q*back).sum(1)<0,-1,1)[:,None]   # соседние кадры с одной стороны, иначе кость пойдёт длинным путём
        back=q; Q.append(q); S.append(s)
    assert worst<.02,f'{clip}: кость сдвинулась, а в игре ей нельзя '+str({k:v for k,v in loose.items() if v>.02})
    data=base64.b64encode(np.round(np.array(Q)*32767).astype('<i2').tobytes()+np.round(np.array(S)*2000).astype('<i2').tobytes()).decode()
    line=f'\t{clip} = {{ seconds = {(last-first)/fps:.4g}, frames = {len(Q)}, data = "{data}" }},\n'; text=re.sub(rf'\t{clip} = \{{[^\n]*\n','',text); text=text[:text.rindex('}')]+line+'}\n'; print('CLIP',clip,len(Q),'кадров',f'{(last-first)/fps:.3f} с, сдвиг прочих костей {worst:.4f}',{k:v for k,v in loose.items() if v>.02} or '')
    assert len(text)<199000,f'{len(text)} знаков: Studio не откроет такой файл'
    open(path,'w',encoding='utf-8',newline='').write(text.replace('\n',end)); print('CLIP всего знаков',len(text))
if GAIT: path=f'{DST}/Creatures/{NAME}.luau'; text=open(path,encoding='utf-8',newline='').read(); open(path,'w',encoding='utf-8',newline='').write(re.sub(r'walk = [\d.]+, run = [\d.]+','walk = %.2f, run = %.2f'%GAIT,text,count=1))

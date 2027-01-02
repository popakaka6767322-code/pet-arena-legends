# python src/ai/motion.py файл.motion.json Движение ../src/shared Существо [каждый какой кадр] : длинное движение для сценки (делает ChatGPT в Blender).
# Ложится в Moves/СуществоScene.luau, рядом с обычными: в файл обычных движений волка больше ничего не влезет. Второй запуск заменяет своё же движение.
import sys,re,os,json,base64,struct
SRC,CLIP,DST,NAME,*more=sys.argv[1:]; STEP=int(more[0]) if more else 2; d=json.load(open(SRC,encoding='utf-8')); raw=base64.b64decode(d['data']); n=d['frames']; bones=len(d['bones'])
body=open(f'{DST}/Creatures/{NAME}.luau',encoding='utf-8').read(); mine=re.findall(r'\{ "(\w+)", \d+, -?[\d.]+',body); move=[int(x) for x in re.search(r'moving = \{([^}]*)\}',body)[1].split(',') if x.strip()]
assert mine==d['bones'] and move==d['moving'],'скелет не тот, что у существа в игре'
turn,shift=bones*8,(1+len(move))*6; assert len(raw)==n*(turn+shift) and (n-1)%STEP==0
keep=range(0,n,STEP); data=b''.join(raw[i*turn:(i+1)*turn] for i in keep)+b''.join(raw[n*turn+i*shift:n*turn+(i+1)*shift] for i in keep)
q=struct.unpack(f'<{len(keep)*bones*4}h',data[:len(keep)*turn]); worst=max(abs(sum((v/32767)**2 for v in q[i:i+4])-1) for i in range(0,len(q),4)); flip=max((q[i+k*1]-q[i-bones*4+k])**2 for i in range(bones*4,len(q),4) for k in range(4))**.5/32767
assert worst<.01 and flip<1,f'повороты битые: {worst:.3f} {flip:.2f}'
path=f'{DST}/Moves/{NAME}Scene.luau'; text=open(path,encoding='utf-8').read() if os.path.exists(path) else '-- Собрано models/src/ai/motion.py, руками не менять.\nreturn {\n}\n'
text=re.sub(rf'\t{CLIP} = \{{[^\n]*\n','',text); text=text[:text.rindex('}')]+f'\t{CLIP} = {{ seconds = {d["seconds"]:.4g}, frames = {len(keep)}, data = "{base64.b64encode(data).decode()}" }},\n}}\n'; assert len(text)<199000
open(path,'w',encoding='utf-8',newline='\n').write(text); print(CLIP,len(keep),'кадров',d['seconds'],'с, знаков',len(text),f'скачок {flip:.2f}')

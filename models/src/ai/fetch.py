# fetch.py: по списку gens.txt (имя, номер генерации) берёт из журнала прямые ссылки Artlist и скачивает недостающее в img/ и glb/
import re,json,subprocess,os,glob; from urllib.parse import unquote,parse_qs,urlparse; from concurrent.futures import ThreadPoolExecutor
os.chdir(os.path.dirname(os.path.abspath(__file__))); G=[l.split() for l in open('gens.txt') if l.strip()]; U={}
def eat(d):
    if not isinstance(d,dict): return
    if d.get('markdownLinks') and d.get('generationIds'):
        bad=set(d.get('failedGenerationIds',[])+d.get('unavailableGenerationIds',[])+d.get('pendingGenerationIds',[])); ids=[i for i in d['generationIds'] if i not in bad]
        if len(ids)==len(d['markdownLinks']):
            for i,l in zip(ids,d['markdownLinks']): U[i]=parse_qs(urlparse(re.search(r'\((https://.*)\)$',l)[1]).query)['u'][0]
    if d.get('fileUrl') and d.get('generationId'): U[d['generationId']]=d['fileUrl']
def walk(x):
    if isinstance(x,str):
        if x[:1]=='{' and 'generationId' in x:
            try: eat(json.loads(x))
            except ValueError: pass
    elif isinstance(x,list): [walk(y) for y in x]
    elif isinstance(x,dict): [walk(y) for y in x.values()]
for l in open('/root/.claude/projects/-home-user-watch-together/e7e428c7-6aa1-54e6-b52f-6d37d994a441.jsonl'):
    if 'artlist' in l: walk(json.loads(l))
def get(a):
    n,i=a; u=U.get(i)
    if not u: return n,'ещё нет ссылки'
    assert urlparse(u).hostname=='cms-toolkit-artifacts.artlist.io'; e='glb' if '.glb' in u else 'png'; f=f'{"glb" if e=="glb" else "img"}/{n}.{e}'; os.makedirs(os.path.dirname(f),exist_ok=True)
    if os.path.exists(f): return n,None
    r=subprocess.run(['curl','-sS','-m','100','--retry','3','--retry-all-errors','-f','-o',f+'.part',u],capture_output=True,text=True)
    if r.returncode: return n,r.stderr[:200]
    os.rename(f+'.part',f); return n,f'{f} {os.path.getsize(f)//1024} КБ'
with ThreadPoolExecutor(6) as p:
    for n,m in p.map(get,G):
        if m: print(n,m)

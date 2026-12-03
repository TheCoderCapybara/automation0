import re,sys,json,pathlib
R=pathlib.Path(sys.argv[1]); err=[]
def strip(s):
    s=re.sub(r'"(?:\\.|[^"\\\n])*"','""',s)
    s=re.sub(r'//[^\n]*','',s); s=re.sub(r'/\*.*?\*/','',s,flags=re.S); return s
gml=list(R.glob('objects/**/*.gml'))+list(R.glob('scripts/**/*.gml'))+list(R.glob('rooms/**/*.gml'))
defs=set(); assigned=set()

for f in gml:
    t=f.read_text(encoding='utf-8-sig'); c=strip(t)
    for a,b in (('{','}'),('(',')'),('[',']')):
        if c.count(a)!=c.count(b): err.append(f'delimitador {a}{b} desbalanceado: {f.relative_to(R)} ({c.count(a)} vs {c.count(b)})')
    defs|=set(re.findall(r'function\s+([A-Za-z_]\w*)\s*\(',c))
    assigned|=set(re.findall(r'\b((?:spr|obj|fnt|snd|scr|rm)_[a-z0-9_]+)\s*=[^=]',c))
names={p.name for p in (R/'sprites').iterdir()}|{p.name for p in (R/'objects').iterdir()}|{p.name for p in (R/'scripts').iterdir()}|{p.name for p in (R/'fonts').iterdir()}|{p.name for p in (R/'rooms').iterdir()}
used=set()
for f in gml:
    c=strip(f.read_text(encoding='utf-8-sig'))
    for m in re.findall(r'\b((?:spr|obj|fnt|snd|scr|rm)_[a-z0-9_]+)\b',c): used.add((m,str(f.relative_to(R))))
miss={}
for m,f in used:
    if m not in names and m not in defs and m not in assigned: miss.setdefault(m,[]).append(f)
for m,fs in sorted(miss.items()): err.append(f'referência a recurso inexistente: {m} em {sorted(set(fs))[:3]}')
# yyp
def jl(p):
    t=p.read_text(encoding='utf-8-sig'); t=re.sub(r',(\s*[}\]])',r'\1',t); return json.loads(t)
yyp=jl(next(R.glob('*.yyp')))
reg=set()
for r in yyp['resources']:
    p=R/r['id']['path']; reg.add(p)
    if not p.exists(): err.append('yyp aponta para arquivo inexistente: '+r['id']['path'])
for kind in ('sprites','objects','scripts','fonts','rooms'):
    for p in (R/kind).glob('*/*.yy'):
        if p not in reg and '.old.' not in p.name: err.append('recurso fora do yyp: '+str(p.relative_to(R)))
for p in (R/'objects').glob('*/*.yy'):
    d=jl(p)
    for ev in d.get('eventList',[]):
        n={0:'Create',1:'Destroy',2:'Alarm',3:'Step',4:'Collision',5:'Keyboard',6:'Mouse',7:'Other',8:'Draw',9:'KeyPress',10:'KeyRelease',11:'Gesture',12:'CleanUp',13:'PreCreate'}[ev['eventType']]
        f=p.parent/f"{n}_{ev['eventNum']}.gml"
        if not f.exists(): err.append(f'evento sem arquivo: {f.relative_to(R)}')
    for f in p.parent.glob('*.gml'):
        m=re.match(r'([A-Za-z]+)_(\d+)\.gml',f.name)
        ids={'Create':0,'Destroy':1,'Alarm':2,'Step':3,'Collision':4,'Keyboard':5,'Mouse':6,'Other':7,'Draw':8,'KeyPress':9,'KeyRelease':10,'CleanUp':12,'PreCreate':13}
        if m and not any(e['eventType']==ids.get(m[1]) and e['eventNum']==int(m[2]) for e in d.get('eventList',[])):
            err.append(f'arquivo de evento não registrado no .yy: {f.relative_to(R)}')
    par=d.get('parentObjectId')
    if par and not (R/par['path']).exists(): err.append(f'pai inexistente em {p.name}')
print(len(gml),'arquivos GML'); print('\n'.join(err) if err else 'OK'); print(len(err),'problemas'); sys.exit(1 if err else 0)

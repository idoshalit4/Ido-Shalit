import re,sys
from bisect import bisect_right
def parse(txt):
    txt=re.sub(r'/\*.*?\*/','',txt,flags=re.S).replace('\\\n',' ').replace('\\\r\n',' ')
    tok=re.compile(r'"[^"]*"|[{}();:,]|[^\s{}();:,"]+').findall(txt); i=0
    root=('root','',{},[]); st=[root]
    while i<len(tok):
        t=tok[i]
        if t=='}': st.pop(); i+=1; continue
        if t==';': i+=1; continue
        n=tok[i+1] if i+1<len(tok) else ''
        if n==':':
            j=i+2; v=[]
            while tok[j] not in(';','}') : v.append(tok[j]); j+=1
            st[-1][2][t]=' '.join(v).strip('"'); i=j; continue
        if n=='(':
            j=i+2; a=[]
            while tok[j]!=')': 
                if tok[j]!=',': a.append(tok[j].strip('"'))
                j+=1
            j+=1
            if j<len(tok) and tok[j]=='{':
                g=(t,a[0] if a else '',{},[]); st[-1][3].append(g); st.append(g); i=j+1
            else: st[-1][2].setdefault(t,[]) ; st[-1][2][t]=st[-1][2][t]+[a] if isinstance(st[-1][2][t],list) else [a]; i=j
            continue
        i+=1
    return root
def fl(a): return [float(x) for s in a for x in re.split(r'[,\s]+',s) if x]
def table(g):
    i1=fl(g[2]['index_1'][0]) if 'index_1' in g[2] else [0]; i2=fl(g[2]['index_2'][0]) if 'index_2' in g[2] else [0]
    v=fl(g[2]['values'][0]); return i1,i2,v
def look(t,x,y):
    a,b,v=t
    def seg(q,z):
        if len(q)==1: return 0,0,0.
        k=min(max(bisect_right(q,z)-1,0),len(q)-2); return k,k+1,(z-q[k])/(q[k+1]-q[k])
    i,i2,f=seg(a,x); j,j2,g=seg(b,y); n=len(b)
    return (v[i*n+j]*(1-f)+v[i2*n+j]*f)*(1-g)+(v[i*n+j2]*(1-f)+v[i2*n+j2]*f)*g
lib=parse(open('lib/nangate45.lib',encoding='latin1').read())[3][0]
wl=[g for g in lib[3] if g[0]=='wire_load' and g[1]=='5K_hvratio_1_1'][0]
wcap=float(wl[2]['capacitance']); fo=sorted((float(a[0]),float(a[1])) for a in wl[2]['fanout_length']); slope=float(wl[2]['slope'])
def wire(n):
    if n<=0: return 0
    for k,l in fo:
        if n<=k: return l*wcap
    return (fo[-1][1]+(n-fo[-1][0])*slope)*wcap
C={}
for g in lib[3]:
    if g[0]!='cell': continue
    pins={}; 
    for p in g[3]:
        if p[0]!='pin': continue
        arcs=[];setup=[]
        for t in p[3]:
            if t[0]!='timing' : continue
            tb={x[0]:table(x) for x in t[3] if x[0] in('cell_rise','cell_fall','rise_transition','fall_transition','rise_constraint','fall_constraint')}
            if 'cell_rise' in tb: arcs.append((t[2]['related_pin'],t[2].get('timing_sense','non_unate'),tb))
            if t[2].get('timing_type')=='setup_rising': setup.append(tb)
        pins[p[1]]=(p[2].get('direction'),float(p[2].get('capacitance',0)),arcs,setup)
    C[g[1]]=pins
def run(f,mem=0.0):
    s=open(f).read(); inst=[]
    for m in re.finditer(r'^\s+(\w+)\s+(?:#\(.*?\)\s*)?(\\\S+ |\w+)\s*\(\s*(\..*?)\);',s,flags=re.S|re.M):
        if m[1] in('module','assign'): continue
        inst.append((m[1],m[2].strip(),dict((a,re.sub(r'\s+','',b)) for a,b in re.findall(r'\.(\w+)\(((?:[^()]|\([^()]*\))*)\)',m[3]))))
    ali={}
    for l,r in re.findall(r'assign\s+(.*?)\s*=\s*(.*?);',s,flags=re.S): 
        ali[re.sub(r'\s+','',l)]=re.sub(r'\s+','',r)
    loads={};drv={};mems=[]
    for ty,n,c in inst:
        if ty not in C: mems.append((ty,n,c)); continue
        for p,net in c.items():
            d=C[ty][p]
            if d[0]=='input': loads.setdefault(net,[]).append(d[1])
            elif net: drv[net]=(ty,n,p,c)
    # memory pins: bus concats; count as one 10fF load per bit
    memout=set()
    for ty,n,c in mems:
        for p,e in c.items():
            for b in e.strip('{}').split(','):
                if p in('instruction','read_data'): memout.add(b)
                else: loads.setdefault(b,[]).append(10.)
    cap=lambda net: sum(loads.get(net,[]))+wire(len(loads.get(net,[])))
    neg=set(n for ty,n,c in inst if ty.startswith('DFF') and c['CK'] not in('clk',))
    ff=[(ty,n,c) for ty,n,c in inst if ty.startswith('DFF')]
    sys.setrecursionlimit(100000); out={}
    for src in('pos','neg'):
        at={}
        def arr(net):
            if net in at: return at[net]
            if net not in drv: at[net]=None; return None
            ty,n,p,c=drv[net]; L=cap(net); res=[None,None]
            for rp,sense,tb in C[ty][p][2]:
                if ty.startswith('DFF'):
                    if rp!='CK' or (n in neg)!=(src=='neg'): continue
                    inp=[(0.,.02,()),(0.,.02,())]
                else: inp=arr(c[rp])
                if inp is None: continue
                for o,(a,b) in enumerate((('cell_rise','rise_transition'),('cell_fall','fall_transition'))):
                    for i in((0,1) if sense=='non_unate' or ty.startswith('DFF') else (o,) if sense=='positive_unate' else (1-o,)):
                        if inp[i] is None: continue
                        t=inp[i][0]+look(tb[a],inp[i][1],L); tr=look(tb[b],inp[i][1],L)
                        if res[o] is None or t>res[o][0]: res[o]=(t,tr,(n,ty,net,inp[i][2]))
            at[net]=res if any(res) else None; return at[net]
        for ty,n,c in ff:
            r=arr(c['D'])
            if not r: continue
            st=C[ty]['D'][3][0]
            for o,k in((0,'rise_constraint'),(1,'fall_constraint')):
                if r[o] is None: continue
                t=r[o][0]+look(st[k],r[o][1],.02); dst='neg' if n in neg else 'pos'
                key=(src,dst); 
                if key not in out or t>out[key][0]: out[key]=(t,n,r[o][2])
        worst=0
        for ty,n,c in mems:
            for p,e in c.items():
                for b in e.strip('{}').split(','):
                    r=arr(b) if b in drv else None
                    if r: worst=max(worst,max(x[0] for x in r if x))
        out[(src,'mem')]=(worst,'','')
    return out,len(ff),len(neg),memout
def chain(c):
    r=[]
    while c: r.append((c[0],c[1])); c=c[3]
    return r[::-1]
for f in sys.argv[1:]:
    o,n,k,_=run(f); per=max([v[0]*(1 if a==b else 2) for (a,b),v in o.items() if b!='mem'])
    print(f"{f} FF={n} neg={k} PERIOD={per*1000:.0f}ps fmax={1/per:.2f}GHz | "+' '.join(f"{a}->{b}={v[0]*1000:.0f}" for (a,b),v in o.items() if v[0]))
    v=o[('pos','pos')]; ch=chain(v[2]); print("   crit:",ch[0][0],"->",v[1],"cells",len(ch))

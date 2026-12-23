"""Keeps things that must not be hit together apart on the chip: the three copies of each voted bit, and the storage of the three hold timers.
  spread.py check layout.def [gap_um]          measures the gaps in a finished layout
  spread.py plan  layout.def gap_um config.json   chooses a place for each of them, near where it is now but far enough from the others, and writes all of them into the config"""
import collections,json,re,sys
W,H=12.96,3.78                                           # size of the flip-flop sg13cmos5l_dfrbpq_1, um
def read(path):
    s=open(path).read()
    if 'POS ' in s: return [0,0,202.08,313.74],{l.split()[1].replace('\\',''):tuple(map(float,l.split()[2:4])) for l in s.splitlines() if l.startswith('POS ')}   # a list printed by check -v
    u=float(re.search(r'UNITS DISTANCE MICRONS (\d+)',s)[1]);die=[float(x)/u for x in re.search(r'DIEAREA \( (\S+) (\S+) \) \( (\S+) (\S+) \)',s).groups()];ff={}
    for n,x,y in re.findall(r'- (\S+) sg13cmos5l_dfrbpq_\d [^;]*?(?:PLACED|FIXED) \( (-?\d+) (-?\d+) \)',s): ff[n.replace('\\','')]=(float(x)/u,float(y)/u)
    return die,ff
def key(n):
    """voted bit -> ('bit', name, copy); timer flip-flop -> ('timer', number)"""
    n=n.replace('/','.')
    m=re.match(r'(.*\bb\[\d+\])\.c([012])\.u$',n)
    if m: return('bit',m[1],int(m[2]))
    m=re.match(r'hv\.t\[(\d)\]\.u\.b\[\d+\]\.c\.u$',n)
    if m: return('timer',int(m[1]))
ORDER=[0,14,1,13,2,12,3,11,4,10,5,9,6,8,7]                # the ring's stages from left to right
PHOTO={f'tdc.t[{i}].p/u':(2.88+13.44*(k//4),45.36+3.78*(k%4)) for k,i in enumerate(ORDER)}|{f'tdc.sh/{n}':(9.6+9.6*j,60.48) for j,n in enumerate(('l0','r','l1','l2'))}   # right above it
TIMER={f'hv.t[{t}].u/b[{i}].c/u':(70+19.2*(i%5),y+15.12*(i//5)) for t,y in enumerate((7.56,83.16,158.76)) for i in range(15)}           # three bands, 40 um apart
def gap(a,b): dx=max(0,abs(a[0]-b[0])-W);dy=max(0,abs(a[1]-b[1])-H);return(dx*dx+dy*dy)**.5
def enemies(ks):
    """for each flip-flop, the ones that it must be kept away from"""
    bits=collections.defaultdict(list);tim=collections.defaultdict(list)
    for n,k in ks.items(): (bits[k[1]] if k[0]=='bit' else tim[k[1]]).append(n)
    e={}
    for g in bits.values():
        for n in g:e[n]=[m for m in g if m!=n]
    for t,g in tim.items():
        for n in g:e[n]=[m for o,h in tim.items() if o!=t for m in h]
    return bits,tim,e
if __name__=='__main__':
    die,ff=read(sys.argv[2]);want=float(sys.argv[3]) if len(sys.argv)>3 else 10;ks={n:key(n) for n in ff if key(n)};bits,tim,e=enemies(ks)
    ok=len(bits)==82 and all(len(g)==3 for g in bits.values()) and sorted(map(len,tim.values()))==[15]*3
    print('PASS ' if ok else 'FAIL ',f'{len(bits)} voted bits with {sum(map(len,bits.values()))} separate flip-flops, {len(tim)} timers with {sum(map(len,tim.values()))}')
    worst=lambda P,ns:min(((gap(P[n],P[m]),n,m) for n in ns for m in e[n]),default=(0,'',''))
    if sys.argv[1]=='check':
        far=max(((abs(ff[n][0]-x)+abs(ff[n][1]-y)),n) for n,(x,y) in PHOTO.items() if n in ff) if any(n in ff for n in PHOTO) else (999,'missing');good=far[0]<25;ok&=good
        print('PASS ' if good else 'FAIL ',f'the photograph sits next to the ring: worst flip-flop is {far[0]:.0f} um from its place')
        for t,ns in(('copies of one bit',[n for g in bits.values() for n in g]),('different hold timers',[n for g in tim.values() for n in g])):
            g=worst(ff,ns);close=sum(gap(ff[n],ff[m])<want for n in ns for m in e[n])//2;good=g[0]>=want;ok&=good
            print('PASS ' if good else 'FAIL ',f'{t}: nearest two are {g[0]:.1f} um apart, {close} pairs nearer than {want:g} um')
        if '-v' in sys.argv:
            for n in ks: print('POS',n,*ff[n])
        sys.exit(not ok)
    # plan: aim 18 um wider than asked, because the layout tool shifts cells afterwards. Move as few flip-flops as possible, each to the nearest place that is far enough from everything it must avoid
    goal=want+18;P=dict(ff);moved=set();x0,y0,x1,y1=die[0]+3,die[1]+4,die[2]-3-W,die[3]-4-H
    sites=[(x0+i*(x1-18-x0)/40,round((y0+j*H)/H)*H) for i in range(41) for j in range(int((y1-y0)/H))]
    sites=[s for s in sites if not(s[0]<62 and s[1]<68)]                     # the hand-drawn ring and its photograph sit there
    edge=lambda n:ks[n][0]=='timer' and ff[n][0]>x1-15                     # timers crowd the right edge, where the tool pushes them about: bring them in
    inside=lambda n:ff[n][0]<62 and ff[n][1]<68
    load=lambda s,n:sum(abs(P[m][0]-s[0])<W and abs(P[m][1]-s[1])<H*.9 for m in P if m!=n)
    P.update({n:v for n,v in TIMER.items() if n in P});ff={**ff,**{n:P[n] for n in TIMER if n in P}}
    for sweep in range(30):
        badn=[n for n in ks if ((edge(n) or inside(n)) and n not in moved) or any(gap(P[n],P[m])<goal for m in e[n])]
        if not badn: break
        for n in badn:
            if all(gap(P[n],P[m])>=goal for m in e[n]) and (n in moved or not(edge(n) or inside(n))): continue
            c=[(abs(s[0]-ff[n][0])+abs(s[1]-ff[n][1])+30*load(s,n),s) for s in sites if all(gap(s,P[m])>=goal for m in e[n])]
            if c: P[n]=min(c)[1];moved.add(n)
    print(f'INFO  {len(moved)} flip-flops moved after {sweep} rounds; nearest pair planned: {worst(P,list(ks))[0]:.1f} um')
    lines=open(sys.argv[4]).read();lines=re.sub(r'\n  "//": "Written by layout/spread.py[^\n]*\n  "MANUAL_GLOBAL_PLACEMENTS": \{.*?\n  \},\n','\n',lines,flags=re.S)
    P.update(PHOTO);body=',\n'.join(f'    {json.dumps(n)}: {{"location": [{P[n][0]:.2f}, {P[n][1]:.2f}], "orientation": "N"}}' for n in sorted(list(ks)+list(PHOTO)))
    lines=lines.replace('\n  "//": "Hold slack margin','\n  "//": "Written by layout/spread.py: copies of one bit, and the hold timers, are kept apart.",\n  "MANUAL_GLOBAL_PLACEMENTS": {\n'+body+'\n  },\n\n  "//": "Hold slack margin',1)
    json.loads(lines);open(sys.argv[4],'w').write(lines)

"""Checks in a finished netlist that the hand-drawn ring drives its flip-flops directly, that the shutter drives the photograph directly, and that
all three hold timers are there. usage: netlist [sdf]"""
import re,sys
n=open(sys.argv[1]).read();bad=0
C=[(c,i.lstrip('\\'),{p:v.strip() for p,v in re.findall(r'\.(\w+)\s*\((.*?)\)',b,re.S)}) for c,i,b in re.findall(r'(sg13cmos5l_\w+)\s+(\S+)\s*\((.*?)\);',n,re.S)]
def chk(ok,m):
    global bad;print('PASS ' if ok else 'FAIL ',m);bad+=not ok
m=re.search(r'herald_ring\s+\\?(\S+)\s*\((.*?)\);',n,re.S);chk(m is not None,'the hand-drawn ring is there')
bus=[x.strip().lstrip('\\').strip() for x in re.search(r'\.n\s*\(\s*\{(.*?)\}',m[2],re.S)[1].split(',')] if '{' in m[2] else []
norm=lambda x:x.lstrip('\\').strip()
load=[[y for y in C if any(p in('A','B','C','D','CLK','A1','A2','B1','A_N','B_N') and norm(v)==t for p,v in y[2].items())] for t in bus]
direct=sum(any('dfr' in y[0] and 'tdc' in y[1] and norm(y[2]['D'])==t for y in l) for t,l in zip(bus,load))
if direct<15:print('INFO ',m[0][:300].replace('\n',' '),[y[2]['D'] for y in C if 'dfr' in y[0] and 'tdc' in y[1]][:4])
chk(len(bus)==15 and direct==15,f'{direct} of 15 ring outputs go straight to their photograph flip-flop, with nothing in between')
leaf=[y for y in C if 'tdc' in y[1] and re.search(r'sh\W+l[012]',y[1])];ff=[sum(y[2].get('X')==z[2].get('CLK') for z in C) for y in leaf]
chk(len(leaf)==3 and sum(ff) in(16,17),f'three shutter buffers fire {ff} flip-flops directly')
for t in range(3):
    k=[y for y in C if re.search(r'hv\W+t\W+%d\W+u\W+b\W'%t,y[1]) and 'dfr' in y[0]];chk(len(k)==15 and len({y[2]['Q'] for y in k})==15,f'hold timer {t+1} has its own {len(k)} flip-flops')
if len(sys.argv)>2:
    w=[(max(float(v) for v in re.findall(r'[\d.]+',m[3])),m[1]) for m in re.finditer(r'\(INTERCONNECT (\S+) (\S+) (.*?)\)\s*\n',open(sys.argv[2]).read()) if 'tdc' in m[1]]
    if w: print(f'INFO  slowest wire in the timing block: {1000*max(w)[0]:.0f} ps')
sys.exit(bad>0)

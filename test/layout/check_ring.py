"""Checks in a finished netlist that the delay ring is still 15 gates in a loop, that the shutter drives the photograph directly, and that
all three hold timers are there. usage: netlist [sdf]"""
import re,sys
n=open(sys.argv[1]).read();bad=0
C=[(c,i.lstrip('\\'),{p:v.strip() for p,v in re.findall(r'\.(\w+)\s*\((.*?)\)',b,re.S)}) for c,i,b in re.findall(r'(sg13cmos5l_\w+)\s+(\S+)\s*\((.*?)\);',n,re.S)]
def chk(ok,m):
    global bad;print('PASS ' if ok else 'FAIL ',m);bad+=not ok
start=[x for x in C if 'nand3' in x[0] and 'tdc' in x[1]];chk(len(start)==1,'one start gate')
x=start[0];seen=[x[1]];net=x[2]['Y']
while True:
    nxt=[y for y in C if 'inv' in y[0] and 'tdc' in y[1] and y[2].get('A')==net]
    if len(nxt)!=1 or nxt[0][1] in seen: break
    x=nxt[0];seen.append(x[1]);net=x[2]['Y']
chk(len(seen)==15 and net in(start[0][2]['A'],start[0][2]['B'],start[0][2]['C']),f'the ring is {len(seen)} gates and closes on itself with nothing inserted')
leaf=[y for y in C if 'tdc' in y[1] and re.search(r'sh\W+l[012]',y[1])];ff=[sum(y[2].get('X')==z[2].get('CLK') for z in C) for y in leaf]
chk(len(leaf)==3 and sum(ff) in(16,17),f'three shutter buffers fire {ff} flip-flops directly')
for t in range(3):
    k=[y for y in C if re.search(r'hv\W+t\W+%d\W+u\W+b\W'%t,y[1]) and 'dfr' in y[0]];chk(len(k)==15 and len({y[2]['Q'] for y in k})==15,f'hold timer {t+1} has its own {len(k)} flip-flops')
if len(sys.argv)>2:
    w=[(max(float(v) for v in re.findall(r'[\d.]+',m[3])),m[1]) for m in re.finditer(r'\(INTERCONNECT (\S+) (\S+) (.*?)\)\s*\n',open(sys.argv[2]).read()) if 'tdc' in m[1]]
    if w: print(f'INFO  slowest wire in the timing block: {1000*max(w)[0]:.0f} ps')
sys.exit(bad>0)

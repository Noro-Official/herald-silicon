"""Flips every flip-flop of a finished layout, one at a time, and reports what each flip did to the holds.
usage: PDK=path strike.py netlist typ.sdf [trials]        Needs Icarus Verilog."""
import collections,os,re,subprocess,sys,tempfile
here=os.path.dirname(os.path.abspath(__file__));nl,sdf=map(os.path.abspath,sys.argv[1:3]);trials=int(sys.argv[3]) if len(sys.argv)>3 else 10
V=os.environ['PDK']+'/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/verilog/';w=tempfile.mkdtemp();P=os.cpu_count()
subprocess.check_call([sys.executable,here+'/sim_cells.py',V+'sg13cmos5l_stdcell.v',w+'/cells.v']);subprocess.check_call([sys.executable,here+'/flatten_names.py',w,nl,sdf,sdf,sdf])
n=open(w+'/gl.v').read();ff=[]
real={re.sub(r'[^A-Za-z0-9_]','_',i.lstrip('\\')):re.search(r'\.Q\w*\s*\(\s*\\?(.*?)\s*\)',b)[1] for i,b in re.findall(r'sg13cmos5l_dfr\w+\s+(\S+)\s*\((.*?)\);',open(nl).read(),re.S)}   # named by what they store
def tag(m): ff.append(real[m[2]]);return f'{m[1]} #(.ID({len(ff)-1})) {m[2]} '
n=re.sub(r'(sg13cmos5l_dfr\w+)\s+(\S+)\s',tag,n);open(w+'/gl.v','w').write(n)
# the library's flip-flop, with a storage node that the test can flip
c=open(w+'/cells.v').read()
def model(m):
    q=[p for p in('Q','Q_N') if re.search(r'\b'+p+r'\b',m[2])]
    out=', '.join('output '+p for p in q);path=''.join(f'(posedge CLK => ({p} +: D)) = 0; (negedge RESET_B => ({p} +: 1\'b0)) = 0; ' for p in q)
    return (f"module {m[1]} ({out}, input CLK, D, RESET_B); parameter ID=0; reg s=0; always @(posedge CLK or negedge RESET_B) if(!RESET_B) s<=0; else s<=D;\n"
      " always @(tb.strike) if(tb.target==ID) s=~s; "+''.join(f"assign {p}={'~' if p=='Q_N' else ''}s; " for p in q)+f"\n specify {path}endspecify endmodule")
c=re.sub(r'module (sg13cmos5l_dfr\w+)\s*(\(.*?\);.*?)endmodule',model,c,flags=re.S);open(w+'/cells.v','w').write(c)
ps=[]
for k in range(P):
    subprocess.check_call(['iverilog','-g2012','-gspecify',f'-DNFF={len(ff)}',f'-DSDF="{w}/typ.sdf"',f'-DOUT="{w}/o{k}"','-s','tb','-o',f'{w}/s{k}',here+'/tb_strike.v',here+'/../../src/ring/herald_ring_model.v',w+'/gl.v',w+'/cells.v',V+'sg13cmos5l_udp.v'])
    ps.append(subprocess.Popen(['vvp',f'{w}/s{k}',f'+first={k}',f'+step={P}',f'+trials={trials}'],stdout=open(f'{w}/l{k}','w'),stderr=subprocess.STDOUT))
for p in ps:p.wait()
log=''.join(open(f'{w}/l{k}').read() for k in range(P));res=sorted([list(map(int,l.split()[1:])) for k in range(P) for l in open(f'{w}/o{k}') if l.startswith('ff')])
for l in log.splitlines():
    if 'FAIL' in l: print(l)
N=len(ff)*trials;S=[sum(r[i] for r in res) for i in range(2,8)]
print(f'INFO  {len(ff)} flip-flops, {trials} flips each at random moments: {N} flips')
for t,v in zip(('hold missing','hold too short','hold too long','hold that should not be there','next event also affected','still wrong after that'),S): print(f'INFO  {t}: {v} ({100*v/N:.2f}%)')
def group(x): return re.sub(r'\d+','#',re.sub(r'[\\\[\]]','',x))
for i,t in((4,'too long'),(5,'should not be there'),(7,'still wrong'),(6,'next event'),(2,'missing'),(3,'too short')):
    g=collections.Counter()
    for r in res:
        if r[i]: g[ff[r[0]]]+=r[i]
    if g: print(f'  {t}:',', '.join(f'{k} {v}' for k,v in g.most_common(14)))
ok=len(res)==len(ff) and 'FAIL' not in log;print('PASS  strike run complete' if ok else 'FAIL  strike run incomplete');sys.exit(not ok)

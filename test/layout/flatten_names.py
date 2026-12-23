"""Gives the finished netlist and its SDF plain instance names, because Icarus cannot follow escaped ones.
usage: work_dir netlist fast.sdf typ.sdf slow.sdf"""
import re,sys
w,nl,*sdf=sys.argv[1:]; n=open(nl).read()
san=lambda x:re.sub(r'[^A-Za-z0-9_]','_',x)
n=re.sub(r'(sg13cmos5l_\w+) \\(\S+) ',lambda m:f'{m[1]} {san(m[2])} ',n); open(w+'/gl.v','w').write(n)
for c,f in zip(('fast','typ','slow'),sdf):
    s=open(f).read()
    s=re.sub(r'\n[^\n]*INTERCONNECT[^\n]*','',s)
    s=re.sub(r'\(INSTANCE ([^)\n]+)\)',lambda m:f'(INSTANCE {san(m[1].replace(chr(92),""))})',s)
    s=re.sub(r'\(([\d.]+)::([\d.]+)\)',lambda m:f'({m[1]}:{(float(m[1])+float(m[2]))/2:.4f}:{m[2]})',s)
    s=re.sub(r'\n \(CELL\n  \(CELLTYPE "tt_um_herald_hold"\)\n  \(INSTANCE\)\n  \(DELAY\n   \(ABSOLUTE\n   \)\n  \)\n \)','',s)
    open(f'{w}/{c}.sdf','w').write(s)

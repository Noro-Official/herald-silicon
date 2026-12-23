"""Gives the finished netlist and its SDF plain instance names, because Icarus cannot follow escaped ones. usage: out_dir work_dir"""
import re,sys
o,w=sys.argv[1:]; n=open(o+'/herald.nl.v').read()
san=lambda x:re.sub(r'[^A-Za-z0-9_]','_',x)
n=re.sub(r'(sg13cmos5l_\w+) \\(\S+) ',lambda m:f'{m[1]} {san(m[2])} ',n); open(w+'/gl.v','w').write(n)
for c in('fast','typ','slow'):
    s=open(f'{o}/herald_{c}.sdf').read()
    s=re.sub(r'\n[^\n]*INTERCONNECT[^\n]*','',s)
    s=re.sub(r'\(INSTANCE ([^)\n]+)\)',lambda m:f'(INSTANCE {san(m[1].replace(chr(92),""))})',s)
    s=re.sub(r'\(([\d.]+)::([\d.]+)\)',lambda m:f'({m[1]}:{(float(m[1])+float(m[2]))/2:.4f}:{m[2]})',s)
    s=re.sub(r'\n \(CELL\n  \(CELLTYPE "tt_um_herald_hold"\)\n  \(INSTANCE\)\n  \(DELAY\n   \(ABSOLUTE\n   \)\n  \)\n \)','',s)
    open(f'{w}/{c}.sdf','w').write(s)

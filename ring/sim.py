"""Transistor-level simulation of the delay ring as extracted from its layout: foundry PSP models, drawn junction areas, wire capacitance.
usage: PDK_ROOT=... NGSPICE=... sim.py shard n_shards > results.csv
Runs: tune (each setting against temperature and supply), pvt (process corners), mm (mismatch), proc (process spread), noise (supply ripple).
`lib` is the same measurement on a ring of library gates, for comparison."""
import os,re,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));P=os.environ['PDK_ROOT']+'/ihp-sg13cmos5l/';M=P+'libs.tech/ngspice/models/';NG=os.environ.get('NGSPICE','ngspice')
RES=dict(mos_tt='res_typ',mos_ff='res_bcs',mos_ss='res_wcs',mos_sf='res_typ',mos_fs='res_typ')
def drawn(code,mm=False):
    s=open(HERE+'/ring_pex.spice').read();f='ring_pex.spice'
    if mm:f='ring_mm.spice'                                                          # every device drawn from its own mismatch
    pins=re.search(r'\.subckt herald_flat (.*?)\nX',s,re.S)[1].replace('\n+',' ').split()
    q=lambda p:{'VPWR':'vr','VGND':'0'}.get(p,p.replace('[','').replace(']',''))
    return [f'.include {HERE}/{f}','Xring '+' '.join(map(q,pins))+' herald_flat']+[f'VS{k} s{k} 0 {"{VV}" if k==code else 0}' for k in range(8)]+[f'CL{i} n{i} 0 10f' for i in range(15)]
open(HERE+'/ring_mm.spice','w').write(re.sub(r'(?m)^(X\d.*)$',r'\1 mm_ok=1',open(HERE+'/ring_pex.spice').read()))
def library(_):                                                                       # 5 fF per node: a flip-flop input and a short wire
    L=[f'.include {P}libs.ref/sg13cmos5l_stdcell/spice/sg13cmos5l_stdcell.spice','X0 n0 en vr n14 vr 0 sg13cmos5l_nand3_1']
    return L+[f'X{i} n{i} n{i-1} vr 0 sg13cmos5l_inv_1' for i in range(1,15)]+[f'C{i} n{i} 0 5f' for i in range(15)]
def edges(code,corner='mos_tt',T=27,V=1.2,seed=None,res=None,tstop=12,vsrc=None):
    for nudge in range(6):                                                            # a start point that will not converge gets another method, or 0.1 mV more
        v=V+1e-4*(nudge//3);d=tempfile.mkdtemp();base=corner.replace('_mismatch','').replace('_stat','')
        L=['*',f'.lib {M}cornerMOSlv.lib {corner}',f'.lib {M}cornerRES.lib {res or RES[base]+("_mismatch" if "mismatch" in corner else "")}',f'.param VV={v}',f'.temp {T}',
           vsrc or f'Vd vr 0 {v}',f'Ven en 0 pwl(0 0 1n 0 1.03n {v})']+([f'.option seed={seed}'] if seed else [])+(library(code) if code=='lib' else drawn(code,'mismatch' in corner))
        L+=[['.option method=gear reltol=1e-3','.option method=gear reltol=1e-3 gmin=1e-10 itl1=1000','.option method=trap reltol=2e-3 rshunt=1e11 itl1=1000'][nudge%3],f'.tran 2p {tstop}n','.control','set wr_singlescale','run',f'wrdata {d}/o '+' '.join(f'v(n{i})' for i in range(15)),'.endc','.end']
        open(d+'/a.sp','w').write('\n'.join(L)+'\n')
        subprocess.run([NG,'-b',d+'/a.sp'],capture_output=True,cwd=os.environ.get('OSDI_DIR',HERE),env=dict(os.environ,OMP_NUM_THREADS='1'))
        try:a=np.loadtxt(d+'/o')
        except Exception:continue
        finally:subprocess.run(['rm','-rf',d])
        t=a[:,0]*1e9;e=[]
        for i in range(15):
            y=a[:,1+i]-V/2;k=np.where(y[:-1]*y[1:]<0)[0];k=k[t[k]>1.0];e+=[t[j]-y[j]*(t[j+1]-t[j])/(y[j+1]-y[j]) for j in k]
        return np.sort(e)
    return np.zeros(0)
def step(e):
    """mean gate delay over whole laps, first half lap left out; and the widest departure of one bin from it"""
    if len(e)<48:return float('nan'),float('nan')
    n=(len(e)-16)//30*30;b=np.diff(e[15:16+n]).reshape(-1,30).mean(0)*1000;return b.mean(),abs(b/b.mean()-1).max()
def job(j):
    tag,code,corner,T,V,seed=j[:6];x=''
    if tag=='noise':                                                                   # 24 mV of ripple (2% each way is 48 mV peak to peak) at eight phases
        f=j[6];clean=edges(code,tstop=14);D={g:[] for g in(2,5,10)}
        for ph in range(8):
            e=edges(code,tstop=14,vsrc=f'Vd vr 0 sin(1.2 0.024 {f}meg 0 0 {45*ph})');n=min(len(e),len(clean))
            for g in D:
                k=np.searchsorted(clean,clean[0]+g)
                if k<n:D[g].append(1000*((e[k]-e[0])-(clean[k]-clean[0])))
        s,b=step(clean);x=','.join(f'{np.std(D[g])if D[g] else float("nan"):.1f}' for g in D)+f',{f}'
    else:
        slow=T<0 or 'ss' in corner or(code!='lib' and code>4);q=(code,corner,T,V,seed,'res_stat' if tag=='proc' else None);e=edges(*q,18 if slow else 11)
        if 1<=len(e)<48:e=edges(*q,60);x='slow'                                          # very slow: look again for longer
        s,b=step(e);x=x if len(e) else 'no start point'
    print(f'ROW,{tag},{code},{corner},{T},{V},{seed or ""},{s:.3f},{b:.4f},{x}',flush=True)
def jobs():
    S=(1.14,1.2,1.26);J=[('tune',c,'mos_tt',T,V,None) for T in(0,27,60,85) for c in(0,2,3,4,5,6,7) for V in S]+[('tune','lib','mos_tt',T,V,None) for T in(0,27,60,85) for V in S]
    J+=[('pvt',c,k,T,V,None) for c in('lib',0,4) for k in RES for T in(-40,27,125) for V in(1.08,1.2,1.32)]
    J+=[('mm',4,'mos_tt_mismatch',27,1.2,s) for s in range(1,101)]+[('proc',4,'mos_tt_stat',27,V,s) for s in range(1,101) for V in S]
    return J+[('noise',c,'mos_tt',27,1.2,None,f) for c in('lib',0,4,5) for f in(20,50,200)]
if __name__=='__main__':
    k,n=map(int,sys.argv[1:3])
    with ThreadPoolExecutor(os.cpu_count()) as x:list(x.map(job,jobs()[k::n]))
    print('DONE',k)

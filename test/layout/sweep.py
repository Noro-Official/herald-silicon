import sys
R=[l.split() for l in open(sys.argv[1])];g=[float(r[0]) for r in R];c=[int(r[1]) for r in R]
n=len(g);p=sorted(range(n),key=lambda i:g[i]);sl=sorted((c[i+300]-c[i])/(g[i+300]-g[i]) for i in range(0,n-300,7));s=sl[len(sl)//2];o=sorted(c[i]-s*g[i] for i in range(n))[n//2]
e=[(c[i]-o)/s-g[i] for i in range(n)];bad=[i for i in range(n) if abs(e[i])>0.2]
print(f'{1000/s:.2f} ps per step, offset {o:.1f} steps, rms {1000*(sum(x*x for x in e if abs(x)<.2)/(n-len(bad)))**.5:.0f} ps, worst {1000*max(map(abs,e)):.0f} ps, whole-lap errors {len(bad)} of {n}')
for i in bad[:14]: print(' ',g[i],c[i],'pos',c[i]%30,R[i][2],f'{e[i]*1000:.0f} ps')

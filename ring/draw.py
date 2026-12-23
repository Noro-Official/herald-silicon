"""The Herald delay ring, drawn by hand: every shape below is placed by coordinate (um). Writes herald_ring.gds and herald_ring.lef
in the current folder. usage: PDK_ROOT=... python3 draw.py
Rows from the bottom: resistors and tap switches; bias transistors; the starved NMOS, NMOS, wiring, PMOS and starved PMOS of the 15 stages; buffers."""
import klayout.db as db,sys,os
PDK=os.environ['PDK_ROOT']+'/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/gds/sg13cmos5l_stdcell.gds'
L=db.Layout();L.dbu=.001;o=db.LoadLayoutOptions();L.read(PDK);NAME='herald_ring';C=L.create_cell(NAME)
Y=dict(act=(1,0),poly=(5,0),cont=(6,0),m1=(8,0),v1=(19,0),m2=(10,0),v2=(29,0),m3=(30,0),psd=(14,0),nw=(31,0),sal=(28,0),ext=(111,0),pres=(128,0),bnd=(189,4))
LY={k:L.layer(*v) for k,v in Y.items()};W,H=50.4,37.8
g=lambda v:round(v*200)*5                                 # 5 nm grid
def box(l,x0,y0,x1,y1):C.shapes(LY[l]).insert(db.Box(g(min(x0,x1)),g(min(y0,y1)),g(max(x0,x1)),g(max(y0,y1))))
def cen(l,x,y,w,h):box(l,x-w/2,y-h/2,x+w/2,y+h/2)
def conts(x,y0,y1,l='cont',s=.16,p=.36,enc=.07):           # a column of contacts
    n=int((y1-y0-2*enc-s+1e-6)//p)+1;o=(y0+y1)/2-(n-1)*p/2
    for i in range(n):cen(l,x,o+i*p,s,s)
def vcol(l,x,y0,y1,w=.16):box(l,x-w/2,y0,x+w/2,y1)
def hrow(l,x0,x1,y,h=.2):box(l,x0,y-h/2,x1,y+h/2)
def via(v,x,y,flat=False):                               # one via with landing on both metals; flat: metal 2 landing lies along its wire
    a,b=('m1','m2') if v=='v1' else('m2','m3');cen(v,x,y,.19,.19);F=lambda l:(.3,.2) if flat and l=='m2' else(.21,.3);cen(a,x,y,*F(a));cen(b,x,y,*F(b))
def vias(v,x0,y0,x1,y1,p=.5):
    nx=max(1,int((x1-x0-.3)//p)+1);ny=max(1,int((y1-y0-.3)//p)+1)
    for i in range(nx):
        for j in range(ny):cen(v,(x0+x1)/2+(i-(nx-1)/2)*p,(y0+y1)/2+(j-(ny-1)/2)*p,.19,.19)
def pin(l,name,x0,y0,x1,y1):
    n=Y[l][0];C.shapes(L.layer(n,2)).insert(db.Box(g(x0),g(y0),g(x1),g(y1)));box(l,x0,y0,x1,y1)
    t=db.Text(name,db.Trans(g((x0+x1)/2),g((y0+y1)/2)));C.shapes(L.layer(n,25)).insert(t);PINS.append((name,l,x0,y0,x1,y1))
PINS=[]
# ---- the 15 stages, folded into one row so that every hop is one or two places
order=[0,14,1,13,2,12,3,11,4,10,5,9,6,8,7];pos={s:i for i,s in enumerate(order)};cx=lambda p:3.4+2.88*p
yB,yN,yP,yBP,yR=17.9,21.25,24.8,26.6,32.9;T=lambda k:22.3+.42*k
hop=[(min(cx(pos[i]),cx(pos[(i+1)%15])-.6),max(cx(pos[i]),cx(pos[(i+1)%15])-.6),i) for i in range(15)];trk={};used=[-9]*4
for a,b,i in sorted(hop):
    k=next(k for k in range(4) if used[k]<a-.6);used[k]=b;trk[i]=k
for i in range(15):
    x=cx(pos[i]);a_t=T(trk[(i-1)%15]);y_t=T(trk[i])
    # starved NMOS, two fingers: ground | nn | ground
    box('act',x-.73,yB,x+.73,yB+2.5)
    for s in(-1,1):vcol('poly',x+s*.29,16.95,yB+2.68,.2);conts(x+s*.58,yB,yB+2.5);vcol('m1',x+s*.58,yB,yB+2.5);[via('v1',x+s*.58,yB+.5+.5*k) for k in range(4)]
    conts(x,yB,yB+2.5);vcol('m1',x,yB,20.85);hrow('m1',x-.90,x+.90,20.75)
    # NMOS pair in series: nn |E| . |A| y |A| . |E| nn
    box('act',x-.97,yN,x+.97,yN+.7)
    for s in(-1,1):vcol('m1',x+s*.82,20.65,yN+.7);conts(x+s*.82,yN,yN+.7);vcol('poly',x+s*.255,yN-.18,yP+1.18,.13)
    vcol('poly',x-.565,yN-.49,yN+.88,.13);vcol('poly',x+.565,yN-.49,23.2,.13);box('poly',x-.63,yN-.49,x+.63,yN-.36)
    # PMOS and the small PMOS that parks the ring
    box('act',x-.66,yP,x+.66,yP+1);box('act',x+.6,yP,x+1.22,yP+.4)
    for s in(-1,1):conts(x+s*.51,yP,yP+1);vcol('m1',x+s*.51,yP,26.25)
    cen('cont',x+1.07,yP+.2,.16,.16);vcol('m1',x+1.07,24.35,yP+.4);hrow('m1',x-.08,x+1.15,24.45)
    conts(x,yN,yN+.7);conts(x,yP,yP+1);vcol('m1',x,yN,yP+1)
    box('poly',x-.75,22.4,x+.32,22.7);cen('cont',x-.6,22.55,.16,.16);vcol('m1',x-.6,min(22.4,a_t-.15),max(22.7,a_t+.15),.2)
    box('poly',x+.5,22.9,x+.88,23.2);cen('cont',x+.665,23.05,.16,.16);vcol('poly',x+.815,22.9,yP+.58,.13);vcol('m1',x+.665,22.9,T(4)+.15,.2);via('v1',x+.665,T(4),True)
    # starved PMOS: supply | pp | supply
    box('act',x-.73,yBP,x+.73,yBP+5);conts(x,yBP,yBP+5);vcol('m1',x,26.05,yBP+5);hrow('m1',x-.59,x+.59,26.15)
    for s in(-1,1):vcol('poly',x+s*.29,yBP-.18,32.4,.2);conts(x+s*.58,yBP,yBP+5);vcol('m1',x+s*.58,yBP,yBP+5);[via('v1',x+s*.58,yBP+.75+.5*k) for k in range(8)]
    # wires: out on a metal-2 track to the next stage, and up on metal 3 to the buffer
    a,b,_=hop[i];hrow('m2',a-.15,b+.15,y_t);via('v1',x,y_t,True);nx=cx(pos[(i+1)%15])-.6;via('v1',nx,y_t,True)
    cen('v2',x,y_t,.19,.19);vcol('m3',x,y_t-.15,34.735,.2);via('v2',x,34.585);cen('v1',x,34.585,.19,.19);cen('m2',x,34.585,.4,.4)
    # buffer from the library, upside down, with its output up to the top edge
    xl=x-.48
    for n,dx in(('sg13cmos5l_buf_1',0),('sg13cmos5l_fill_2',1.92)):C.insert(db.CellInstArray(L.cell(n).cell_index(),db.Trans(db.Trans.M0,g(xl+dx),g(yR+3.78))))
    vias('v1',xl+1.36,35.5,xl+1.65,35.9);box('m1',xl+1.4,35.5,xl+1.61,35.9);box('m2',xl+1.4,35.5,xl+1.61,H-.0);pin('m2',f'n[{i}]',xl+1.4,H-.6,xl+1.61,H)
C.insert(db.CellInstArray(L.cell('sg13cmos5l_fill_2').cell_index(),db.Trans(db.Trans.M0,g(cx(0)-.48-.96),g(yR+3.78))))
# ---- column 15: the two diodes and the mirror that set both bias lines
x=cx(15);box('act',x-.73,yBP,x+.73,yBP+5)
for s in(-1,1):vcol('poly',x+s*.29,yBP-.18,32.4,.2);conts(x+s*.58,yBP,yBP+5)
conts(x,yBP,yBP+5);vcol('m1',x,yBP,yBP+5);[via('v1',x,yBP+.75+.5*k) for k in range(8)]
vcol('m1',x-.58,yBP,32.4);vcol('m1',x+.58,17.0,yBP+5)
box('act',x-.15,yB,x+.73,yB+2.5);vcol('poly',x+.29,16.95,yB+2.68,.2);conts(x,yB,yB+2.5);conts(x+.58,yB,yB+2.5);vcol('m1',x,yB,yB+2.5);[via('v1',x,yB+.5+.5*k) for k in range(4)]
x0,x1=cx(0)-.73,cx(15)+.73
for y,yy in((16.95,'n'),(32.1,'p')):
    box('poly',x0,y,x1,y+.3);box('m1',x0,y,x1,y+.3)
    for i in range(16):[cen('cont',cx(i)+d,y+.15,.16,.16) for d in(-.36,0,.36)]
box('m2',x0,yB+.3,48.8,yB+2.2);box('m3',x0,yB+.3,cx(14)+.8,yB+2.2);[vias('v2',cx(i)-.35,yB+.35,cx(i)+.35,yB+2.15) for i in range(15)]   # ground bar
box('m2',.8,yBP+.5,x1,yBP+1.0);box('m2',.8,yBP+4.0,x1,yBP+4.5);box('m2',.8,yBP+.5,cx(0)-.42,yBP+4.5)   # slotted: no metal under the ring's own wires
for i in range(16):box('m2',cx(i)-.74 if i<15 else cx(i)-.2,yBP+.5,cx(i)-.42 if i<15 else cx(i)+.2,yBP+4.5);box('m2',cx(i)+.42,yBP+.5,cx(i)+.74,yBP+4.5) if i<15 else None
0                                                                                                         # supply bar
hrow('m2',cx(1)+.5,x+.1,T(4));box('m2',x-.1,T(4)-.1,x+.1,yBP+.6)                                                             # 14 enables tied to the supply
hrow('m2',2.1,cx(0)+.8,T(4));via('v2',2.25,T(4),True);hrow('m3',0,2.35,T(4));pin('m3','en',0,T(4)-.1,.6,T(4)+.1)
box('psd',cx(0)-1.1,yP-.3,cx(15)+1.1,yBP+5.3);box('nw',cx(0)-1.6,yP-.31,cx(15)+1.6,yR+.3)
for i in(2,5,8,11):                                       # ground taps between the stages, so that no transistor is far from one
    x=cx(i)+1.44;box('act',x-.15,yB+.3,x+.15,yB+2.2);box('psd',x-.33,yB+.1,x+.33,yB+2.4);conts(x,yB+.3,yB+2.2);vcol('m1',x,yB+.3,yB+2.2,.26);[via('v1',x,yB+.55+.5*k) for k in range(4)]
# ---- bias transistors: 24 equal fingers, the reference pair in the middle
ax,ay=2.2,10.9;box('act',ax,ay,ax+21.64,ay+5);col=lambda j:ax+.26+.88*j;fin=lambda j:col(j)+.44
for j in range(24):vcol('poly',fin(j),10.2 if 1 else 0,ay+5.18,.5)
for a,b in((0,10),(11,12),(13,23)):box('poly',fin(a)-.25,10.2,fin(b)+.25,10.5)
for j in range(25):
    conts(col(j),ay,ay+5);vcol('m1',col(j),ay,ay+5)
    if j==12:continue
    [via('v1',col(j),y) for y in((11.4,11.9,12.4,12.9) if j%2 else(14.0,14.5,15.0,15.5))]
box('m2',ax,11.1,48.8,13.2);box('m2',ax,13.7,45.6,15.8)
for r in(range(0,11),range(13,24)):
    box('m1',fin(r[0])-.2,10.22,fin(r[-1])+.2,10.48);[cen('cont',fin(j),10.35,.16,.16) for j in r];[via('v1',fin(j),10.35) for j in(r[2],r[5],r[8])]
hrow('m2',2.5,fin(21)+.2,10.35,.3)                                                                                                      # b
cen('cont',fin(12),10.35,.16,.16);vcol('m1',fin(12),9.5,10.5,.2);hrow('m1',fin(12)-.1,19.06,9.6)                                                     # a
vcol('m1',col(12),9.5,ay+.2,.16);hrow('m1',1.98,col(12)+.08,9.6);vcol('m1',2.08,6.3,9.7,.2);hrow('m1',1.98,3.3,6.4);vcol('m1',3.2,5.9,6.5,.2)           # t7
# ---- resistors (unsilicided p+ poly)
def res(xl,yb,w,l):                                      # body from xl to xl+l
    box('sal',xl,yb-.2,xl+l,yb+w+.2);box('pres',xl,yb,xl+l,yb+w)
def strip(xa,xb,yb,w):box('poly',xa,yb,xb,yb+w);box('ext',xa-.18,yb-.18,xb+.18,yb+w+.18);box('psd',xa-.18,yb-.18,xb+.18,yb+w+.18)
def head(x,yb,w):conts(x,yb,yb+w);vcol('m1',x,yb,yb+w,.28)
strip(3.25,19.11,7.0,2);res(3.68,7.0,2,15);head(3.4,7.0,2);head(18.96,7.0,2)
strip(11.85,19.11,3.6,2);res(12.28,3.6,2,6.4);head(12.0,3.6,2);head(18.96,3.6,2);vcol('m1',18.96,3.6,9.7,.2)
tx=lambda k:3.2+1.06*(7-k);strip(tx(7)-.15,tx(0)+.15,3.1,3)
for k in range(7):res(tx(k+1)+.28,3.1,3,.5)
for k in range(8):
    head(tx(k),3.1,3);vcol('m1',tx(k),1.75,3.3,.16);conts(tx(k),1.75,2.35);
hrow('m1',tx(0),12.1,4.6)
for j in range(4):                                       # tap switches, in pairs that share the output
    a=tx(7-2*j);box('act',a-.15,1.75,a+1.21,2.35);conts(a+.53,1.75,2.35);vcol('m1',a+.53,1.75,2.35,.21);via('v1',a+.53,2.05)
    for d,k in((.265,7-2*j),(.795,6-2*j)):
        vcol('poly',a+d,1.05,2.53,.13);cen('poly',a+d,1.2,.3,.3);cen('cont',a+d,1.2,.16,.16);cen('m1',a+d,1.1,.21,.5);via('v1',a+d,1.2);vcol('m2',a+d,0,1.35,.21);pin('m2',f's[{k}]',a+d-.105,0,a+d+.105,.6)
hrow('m2',2.5,tx(1)+.7,2.05,.3);vcol('m2',2.6,1.9,10.5,.2)
via('v1',3.4,8.0);via('v2',3.4,8.0);cen('m2',3.4,8.0,.4,.4);hrow('m3',1.0,3.5,8.0,.3)                                                                             # supply for R1
# ---- bias capacitors: MOS gates, 5 um long
qx=27.0;fx=lambda j:qx+.34+2.5+5.38*j
for y,t in((9.7,'n'),(1.9,'p')):
    box('act',qx,y,qx+16.44,y+6);top=17.1 if t=='n' else 8.45
    for j in range(3):vcol('poly',fx(j),y-.18,top,5)
    for j in range(4):
        X=qx+.15+5.38*j;conts(X,y,y+6);vcol('m1',X,y,y+6,.2)
        if t=='n':[via('v1',X,q) for q in(11.4,11.9,12.4,12.9)]
        else:vcol('m2',X,5.15,6.95,.21);[(via('v1',X,q),via('v2',X,q)) for q in(5.3,5.8,6.3,6.8)]
box('poly',26.0,8.15,fx(2)+2.5,8.45);cen('cont',26.2,8.3,.16,.16);via('v1',26.2,8.3);via('v2',26.2,8.3);cen('m2',26.2,8.3,.4,.4);vcol('m3',26.2,8.15,14.9,.2);via('v2',26.2,14.7)
[cen('cont',fx(j)+d,8.3,.16,.16) for j in range(3) for d in(-1,0,1)];box('m1',26.1,8.2,fx(2)+1.2,8.4)
box('psd',qx-.3,1.6,qx+16.74,8.2);box('nw',qx-.6,1.3,45.6,8.6);box('act',44.7,1.9,45.1,7.9);conts(44.9,1.9,7.9);vcol('m1',44.9,1.9,7.9,.2);vcol('m2',44.9,5.15,6.95,.21);[(via('v1',44.9,q),via('v2',44.9,q)) for q in(5.3,5.8,6.3,6.8)]
# ---- supplies: metal-3 bars that the chip's metal-4 straps land on, trunks at both sides, and the guard ring
box('m2',.8,5.0,1.7,yR+.2);box('m3',.8,5.0,48.0,7.0);vias('v2',.85,5.05,1.65,6.95);box('m3',.8,7.7,1.7,8.2);vias('v2',.85,7.75,1.65,8.15)
box('m2',48.7,.3,50.1,H-.3)
box('m1',.84,yR-.22,cx(0),yR+.22);vias('v1',.85,yR-.2,1.65,yR+.2)
box('m1',cx(14)+2.3,yR+3.56,50.1,yR+4.0);box('m1',.26,yR+3.56,cx(0),yR+4.0)
for l,e in(('act',.3),('psd',.27-.15),('m1',.26)):
    w=dict(act=.3,psd=.66,m1=.38)[l]
    box(l,e,e,W-e,e+w);box(l,e,e,e+w,H-e);box(l,W-e-w,e,W-e,H-e)
    if l!='m1':box(l,e,H-e-w,W-e,H-e)
    else:box(l,e,H-e-w,W-e,H-e)
for i in range(int((W-1.4)/.36)):[cen('cont',.8+.36*i,y,.16,.16) for y in(.45,H-.45)]
for i in range(int((H-1.4)/.36)):[cen('cont',x,.8+.36*i,.16,.16) for x in(.45,W-.45)]
vias('v1',49.8,1,50.1,H-1)
x=cx(15)-1.2;vcol('m3',x,14.0,32.45,.3);vias('v2',x-.15,14.1,x+.15,15.5);via('v2',x,32.25);via('v1',x,32.25);cen('m2',x,32.25,.4,.4);
pin('m3','VPWR',.8,5.0,48.0,7.0);pin('m3','VGND',x0,yB+.3,cx(14)+.8,yB+2.2)
box('bnd',0,0,W,H)
C.flatten(True)
for l in list(L.top_cells()):
    if l.name!=NAME:l.prune_cell()
C.shapes(LY['bnd']).clear()
for m in(8,10,30):C.shapes(L.layer(m,2)).clear();C.shapes(L.layer(m,25)).clear()            # labels of the library buffers
for n,l,x0,y0,x1,y1 in PINS:
    m=Y[l][0];C.shapes(L.layer(m,2)).insert(db.Box(g(x0),g(y0),g(x1),g(y1)));C.shapes(L.layer(m,25)).insert(db.Text(n,db.Trans(g((x0+x1)/2),g((y0+y1)/2))))
box('bnd',0,0,W,H)
opt=db.SaveLayoutOptions();opt.write_context_info=False;L.write('herald_ring.gds',opt)
# ---- LEF: what the automatic tools may see
with open('herald_ring.lef','w') as f:
    f.write(f'VERSION 5.8 ;\nBUSBITCHARS "[]" ;\nDIVIDERCHAR "/" ;\nMACRO {NAME}\n  CLASS BLOCK ;\n  FOREIGN {NAME} 0 0 ;\n  ORIGIN 0 0 ;\n  SIZE {W} BY {H} ;\n  SYMMETRY X Y ;\n')
    M=dict(m1='Metal1',m2='Metal2',m3='Metal3')
    for n,l,*r in PINS:
        d,u=('INOUT','POWER' if n=='VPWR' else 'GROUND') if n[0]=='V' else('OUTPUT' if n[0]=='n' else 'INPUT','SIGNAL')
        f.write(f'  PIN {n}\n    DIRECTION {d} ;\n    USE {u} ;\n    PORT\n      LAYER {M[l]} ;\n        RECT '+' '.join(f'{v:.3f}' for v in r)+f' ;\n    END\n  END {n}\n')
    f.write('  OBS\n'+f'    LAYER Metal1 ;\n      RECT 0 0 {W} {H} ;\n')
    for l in('m2','m3'):
        R=db.Region(db.Box(0,0,g(W),g(H)))
        for n,q,x0,y0,x1,y1 in PINS:
            if q==l:R-=db.Region(db.Box(g(x0),g(y0),g(x1),g(y1))).sized(250)
        f.write(f'    LAYER {M[l]} ;\n')
        for t in R.decompose_trapezoids_to_region().each():
            b=t.bbox();f.write(f'      RECT {b.left/1000} {b.bottom/1000} {b.right/1000} {b.top/1000} ;\n')
    f.write(f'  END\nEND {NAME}\nEND LIBRARY\n')
print('hop tracks',trk,'worst overlap ok; pins',len(PINS))

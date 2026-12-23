"""The ring's schematic as a SPICE netlist, for the layout comparison. Not derived from the layout. Sizes in um."""
def text():
    L=['.subckt herald_ring '+' '.join(f'n[{i}]' for i in range(15))+' '+' '.join(f's[{k}]' for k in range(8))+' en VPWR VGND']
    k=[0]
    def M(t,d,g,s,w,l,m=1):
        for _ in range(m):k[0]+=1;L.append(f'X{k[0]} {d} {g} {s} {"VGND" if t=="n" else "VPWR"} sg13_lv_{t}mos w={w}u l={l}u')
    def R(a,b,w,l):k[0]+=1;L.append(f'X{k[0]} {a} {b} VGND rppd w={w}u l={l}u')
    for i in range(15):
        a,y,e=f'x{(i-1)%15}',f'x{i}','en' if i==0 else 'VPWR'
        M('p',f'pp{i}','vbp','VPWR',5,.2,2);M('n',f'nn{i}','vbn','VGND',2.5,.2,2)
        M('p',y,a,f'pp{i}',1,.13,2);M('p',y,e,f'pp{i}',.4,.13)
        for f in 'ab':M('n',y,a,f'ne{f}{i}',.7,.13);M('n',f'ne{f}{i}',e,f'nn{i}',.7,.13)
        M('p',f'b{i}',y,'VPWR',.84,.13);M('n',f'b{i}',y,'VGND',.55,.13);M('p',f'n[{i}]',f'b{i}','VPWR',1.12,.13);M('n',f'n[{i}]',f'b{i}','VGND',.74,.13)
    R('VPWR','a',2,15);R('a','t0',2,6.4)
    for j in range(7):R(f't{j}',f't{j+1}',3,.5)
    for j in range(8):M('n','b',f's[{j}]',f't{j}',.6,.13)
    M('n','t7','a','VGND',5,.5,2);M('n','vbp','b','VGND',5,.5,22)
    M('p','vbp','vbp','VPWR',5,.2);M('p','vbn','vbp','VPWR',5,.2);M('n','vbn','vbn','VGND',2.5,.2)
    M('n','VGND','vbn','VGND',6,5,3);M('p','VPWR','vbp','VPWR',6,5,3)
    return '\n'.join(L+['.ends'])+'\n'
if __name__=='__main__':open('herald_ring_sch.spice','w').write('* Herald delay ring, schematic\n'+text())

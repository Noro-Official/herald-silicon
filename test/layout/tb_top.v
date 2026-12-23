`timescale 1ns/1ps
module tb; reg clk=0,rst_n=0; always #10 clk=~clk; reg x=0,y=0,mark=0,arm=0,can=0,sck=0,mosi=0,csn=1; wire [7:0] uo,uio,oe;
 tt_um_herald_hold u(.ui_in({csn,mosi,sck,can,arm,mark,y,x}),.uo_out(uo),.uio_in(8'h0),.uio_out(uio),.uio_oe(oe),.ena(1'b1),.clk(clk),.rst_n(rst_n)); wire hold=uo[0],miso=uo[6];
 integer win=200,base=0,bs=0; integer e=0,i,j,k,seed=3; task chk(input c,input [8*80-1:0] m); begin $display("%s  %0s",c?"PASS":"FAIL",m); if(!c) e=e+1; end endtask
 reg [7:0] rd; task xfer(input w,input [6:0] a,input [7:0] d); reg [15:0] f; begin f={w,a,d}; csn=0; #200; for(i=15;i>=0;i=i-1) begin mosi=f[i]; #100 sck=1; #50 rd={rd[6:0],miso}; #50 sck=0; end #200 csn=1; #200; end endtask
 task wr(input [6:0] a,input [7:0] d); xfer(1,a,d); endtask task rdr(input [6:0] a); xfer(0,a,0); endtask
 task pair(input real gap,input real w); begin fork begin x=1; #(w) x=0; end begin #(gap) y=1; #(w) y=0; end join end endtask
 task pmark; begin mark=1; #40 mark=0; #60; end endtask
 realtime t0,t1; integer nh=0; always @(posedge hold) begin t0=$realtime; nh=nh+1; end always @(negedge hold) t1=$realtime;
 real g,lap,slope,off,p[0:7]; reg [12:0] gg; integer prev; real err,worst;
 task gapread; begin rdr(10); gg[7:0]=rd; rdr(11); gg[12:8]=rd[4:0]; end endtask
 // events finish within 40 clocks, at any time, for anything thrown at the inputs
 integer busyc=0,maxb=0; always @(posedge clk) begin if(uo[7]) busyc<=busyc+1; else busyc<=0; if(busyc>maxb) maxb=busyc; end
 integer hmax=0,hc=0; always @(posedge clk) begin if(hold) hc<=hc+1; else hc<=0; if(hc>hmax) hmax=hc; end
 initial begin lap=0;
`ifdef GL
  $sdf_annotate(`SDF,u);
`else
  for(i=0;i<15;i=i+1) begin u.tdc.ring.d[i]=$rtoi(1000*0.083*(0.8+0.4*($random(seed)&1023)/1023.0)+0.5)/1000.0; lap=lap+2*u.tdc.ring.d[i]; end
`endif
  #105 rst_n=1; #500; rdr(8); chk(rd==8'h48,"ID register reads 48h"); chk(oe==8'h00&&!hold,"after reset: no hold");
  // The window counts gate delays, which change with temperature. Measure the gate delay first, then ask for 10 ns.
  for(k=1;k<8;k=k+6) begin wr(0,8'h02|(k<<4)); wr(0,8'h06|(k<<4)); #1000 gapread; p[k]=gg; end wr(0,0); win=$rtoi((p[7]-p[1])/120.0*10.0); $display("INFO  window set to %0d steps for 10 ns",win);
  rdr(14); base=rd; rdr(15); bs=rd;
  arm=1; #100 pmark; wr(5,8'd200); wr(1,win[7:0]); wr(2,win[9:8]); pair(3,30); #1000 chk(nh==0,"holds stay off until switched on over SPI"); rdr(14); chk(rd==base+1,"but the pair is counted");
  wr(0,8'h01); wr(3,8'd50); wr(4,0); wr(1,win[7:0]); wr(2,win[9:8]); rdr(7); chk(rd==0,"the ring starts in its fast setting, the one that runs in every corner"); rdr(3); chk(rd==50,"registers read back");
  pmark; pair(3,30); #3000 chk(nh==1&&t1-t0>999&&t1-t0<1001,"a pair 3 ns apart raises a 50-clock hold: 1000 ns");
  gapread; g=gg*lap/30; if(lap>0) chk(g>3.2&&g<3.7,"and the gap is measured, with the fixed 0.4 ns of the stop delay on top"); rdr(9); chk(rd[2]===1'b1,"X came first"); 
  pmark; #0 fork begin y=1;#30 y=0; end begin #4 x=1;#30 x=0; end join #3000 rdr(9); chk(rd[2]===1'b0,"then Y first");
  nh=0; pmark; pair(15,20); #3000 chk(nh==0,"15 ns apart is outside the window: no hold"); rdr(15); chk(rd==bs+1,"counted as not a pair");
  pmark; x=1;#20 x=0; #3000 chk(nh==0,"one tile alone: no hold"); rdr(15); chk(rd==bs+2,"counted once");
  pmark; #4100 pair(1,20); #2000 chk(nh==0,"past the deadline: refused"); rdr(16); chk(rd==1,"and the refusal is counted");
  pmark; pair(1,1.0); #3000 chk(nh==1,"1 ns pulses are caught");
  nh=0; wr(3,8'hFF); wr(4,8'h3F); pmark; pair(1,20); #210000 chk(nh==1&&t1-t0>199999&&t1-t0<200001,"a 16383-clock setting is cut to the 200 us limit");
  pmark; pair(1,20); #2000 chk(hold,"hold running"); can=1; #100 chk(!hold,"the cancel pin ends it"); can=0; pmark; pair(1,20); #2000 arm=0; #100 chk(!hold,"so does the arm pin"); arm=1; #100;
  wr(3,8'd20); wr(4,0);
  err=0; // calibrate against the crystal clock, then measure unknown gaps with only the calibration
  for(k=0;k<8;k=k+1) begin wr(0,8'h02|(k<<4)); wr(0,8'h06|(k<<4)); #1000 gapread; p[k]=gg; end nh=0;
  slope=(p[7]-p[1])/120.0; off=p[1]-slope*20.0; $display("INFO  self-test codes %0.0f %0.0f %0.0f ... %0.0f: %0.2f ps per step (ring set to %0.2f), offset %0.1f steps",p[0],p[1],p[2],p[7],1000/slope,lap/30*1000,off);
  if(lap==0) lap=30/slope; err=1000/slope-lap/30*1000; chk(err<0.3&&err>-0.3,"self-test finds the gate delay to 0.3 ps from the clock alone"); 
  wr(0,8'h01); worst=0; for(k=0;k<150;k=k+1) begin g=(($random(seed)&32'h7fffffff)%9000)/1000.0; #(($random(seed)&1023)/50.0); pair(g,20); #1500 gapread; err=(gg-off)/slope-g; if(err<0) err=-err; if(err>worst) worst=err; end
  $display("INFO  150 random gaps from 0 to 9 ns: worst error %0.0f ps",worst*1000); chk(worst*slope<2.5,"calibrated gaps are right to 2.5 steps");
  // noise storm
  hmax=0; for(k=0;k<20000;k=k+1) begin #(($random(seed)&1023)/20.0); case($random(seed)&3) 0:x=~x; 1:y=~y; 2:begin x=1;y=1;end 3: if(($random(seed)&15)==0) mark=~mark; endcase end x=0;y=0;mark=0; #3000;
  chk(maxb<=41,"20,000 random edges: every event ends within 41 clocks"); chk(hmax<=20,"and no hold runs past its setting"); chk(!uo[7],"the chip is ready again");
  pmark; nh=0; pair(2,20); #2000 chk(nh==1,"and still works");
  $display("%s  summary, %0d failures (longest event %0d clocks)",e?"FAIL":"PASS",e,maxb); $finish; end
 initial #30000000 begin $display("FAIL  timeout"); $finish; end endmodule

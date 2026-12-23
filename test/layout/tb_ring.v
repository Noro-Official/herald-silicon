`timescale 1ns/1ps
// The ring and its decoder with a different random delay in every gate, for gaps from 0 to 150 ns. A node photographed while it is
// switching reads as a coin toss. The answer must follow the true gap with no jumps of a whole lap.
module tbr; reg a=0,b=0,clr=1; integer nb=0; wire [14:0] taps; wire lsb,done; wire [7:0] laps; wire [4:0] pos; wire [12:0] gap; integer seed=7,chip,i,k,bad=0,n=0,tot=0; real T,lap,est,err,worst=0,off,cum[0:30],nom,sum2;
 ring_tdc u(a,a&b,clr,taps,lsb,laps,done); reg [14:0] tm; reg [14:0] last; realtime chg[0:14]; genvar j;
 generate for(j=0;j<15;j=j+1) begin:w always @(u.n[j]) chg[j]=$realtime; end endgenerate
 always @(posedge (a&b)) begin #0.001; for(k=0;k<15;k=k+1) if($realtime-chg[k]<0.012) u.taps[k]=$random(seed); end
 decode d(taps,lsb,laps,pos,gap);
 initial begin for(chip=0;chip<12;chip=chip+1) begin nom=(chip%3==0)?0.030:(chip%3==1)?0.045:0.075; nb=0; lap=0; for(i=0;i<15;i=i+1) begin u.d[i]=$rtoi(1000*nom*(0.8+0.4*($random(seed)&1023)/1023.0)+0.5)/1000.0; lap=lap+2*u.d[i]; end
   worst=0; for(i=0;i<1200;i=i+1) begin T=(i<500)?i*0.00713:(i<1000)?(($random(seed)&32'h7fffffff)%20000)/1000.0:(($random(seed)&32'h7fffffff)%150000)/1000.0; clr=1;a=0;b=0;#5 clr=0;#5 a=1;#(T) b=1; #(3*lap+5); n=n+1;
     est=gap*lap/30; err=est-T; if(err<0) err=-err; if(err>worst) worst=err; if(err>nom*3.2) begin bad=bad+1; nb=nb+1; if(nb<4) $display("  gap %f est %f pos %0d laps %0d lsb %b",T,est,pos,laps,lsb); end end
   $display("INFO  chip %0d: mean gate %0.1f ps, lap %0.2f ns, worst error %0.0f ps, %0d wrong",chip,lap/30*1000,lap,worst*1000,nb); end
  $display("%s  ring: %0d gaps on 12 random chips, %0d wrong by more than 3 gates",bad?"FAIL":"PASS",n,bad); $finish; end endmodule

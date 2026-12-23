`timescale 1ns/1ps
// Radiation test on a finished layout: flips one flip-flop at a random moment, watches the holds, then runs again without a flip to see
// whether damage stays behind. A reset follows, so that every flip is judged alone. Each run has three pairs: one in time, one past the deadline, one in time again. Two exact holds are right.
module tb; integer target=-1; event strike; reg clk=0,rst_n=0; always #10 clk=~clk;
 reg x=0,y=0,mark=0,arm=0,sck=0,mosi=0,csn=1; wire [7:0] uo,uio,oe;
 tt_um_herald_hold u(.ui_in({csn,mosi,sck,1'b0,arm,mark,y,x}),.uo_out(uo),.uio_in(8'h0),.uio_out(uio),.uio_oe(oe),.ena(1'b1),.clk(clk),.rst_n(rst_n)); wire hold=uo[0];
 integer i,k,n,first,step,count,trials,seed,f; integer late,longh,miss,shorth,stay,perm,bad0,runs=0; reg [8*200-1:0] out;
 task xfer(input [6:0] a,input [7:0] d); reg [15:0] w; begin w={1'b1,a,d}; csn=0; #200; for(i=15;i>=0;i=i-1) begin mosi=w[i]; #100 sck=1; #100 sck=0; end #200 csn=1; #200; end endtask
 task init; begin rst_n=0; x=0; y=0; mark=0; arm=0; csn=1; #205 rst_n=1; #300; xfer(1,8'd120); xfer(2,0); xfer(3,8'd20); xfer(4,0); xfer(5,8'd60); xfer(18,8'd14); xfer(0,8'h01); arm=1; #200; end endtask
 realtime t0,s0; integer nh; real wd[0:7], at[0:7];
 always @(posedge hold) begin t0=$realtime; end
 always @(negedge hold) if(nh<8) begin wd[nh]=$realtime-t0; at[nh]=t0-s0; nh=nh+1; end
 // result: 0 right; bit 0 a hold missing; bit 1 one too short; bit 2 one too long; bit 3 one that should not be there
 reg [3:0] r; task one(input hit); real when; integer a,b; begin s0=$realtime; nh=0; when=($random(seed)&32'h7fffffff)%2950+7+(($random(seed)&1023)/100.0);
   fork begin mark=1; #40 mark=0; end begin #205 x=1; #2 y=1; #30 x=0; y=0; end begin #1605 x=1; #2 y=1; #30 x=0; y=0; end
     begin #2300 mark=1; #40 mark=0; end begin #2505 x=1; #2 y=1; #30 x=0; y=0; end begin #3000; end begin if(hit) begin #(when) ->strike; end end #3400; join
   // sort the holds seen: in time after pair 1, in time after pair 3, or anything else
   r=0; a=0; b=0; if(hold) r[2]=1;
   for(k=0;k<nh;k=k+1) if(at[k]>205&&at[k]<700&&!a) begin a=1; if(wd[k]>401) r[2]=1; if(wd[k]<399) r[1]=1; end
     else if(at[k]>2505&&at[k]<3000&&!b) begin b=1; if(wd[k]>401) r[2]=1; if(wd[k]<399) r[1]=1; end else r[3]=1;
   if(!a||!b) r[0]=1; end endtask
 initial begin nh=0; `ifdef SDF $sdf_annotate(`SDF,u); `endif
  if(!$value$plusargs("first=%d",first)) first=0; if(!$value$plusargs("step=%d",step)) step=1; if(!$value$plusargs("trials=%d",trials)) trials=10;
  seed=first+1; f=$fopen(`OUT,"w"); init; one(0); bad0=r; $fdisplay(f,"clean %0d %0d",bad0,nh); if(bad0) begin $display("FAIL  no strike, but %b",r); $finish; end
  for(target=first;target<`NFF;target=target+step) begin late=0; longh=0; miss=0; shorth=0; stay=0; perm=0;
   for(n=0;n<trials;n=n+1) begin one(1); late=late+r[3]; longh=longh+r[2]; shorth=shorth+r[1]; miss=miss+r[0]; one(0);
     if(r!=0) begin stay=stay+1; one(0); if(r!=0) perm=perm+1; end init; end
   $fdisplay(f,"ff %0d %0d %0d %0d %0d %0d %0d %0d",target,trials,miss,shorth,longh,late,stay,perm); end
  $finish; end endmodule

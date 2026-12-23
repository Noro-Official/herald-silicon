`timescale 1ns/1ps
// Plays breakwater's syndrome counts into the chip, one round per microsecond, and checks its decision against the library's, round for round.
module tb; reg clk=0,rst_n=0; always #10 clk=~clk; reg mark=0,arm=0,sck=0,mosi=0,csn=1; reg [7:0] cnt=0; wire [7:0] uo,uio,oe; wire hold=uo[0];
 tt_um_herald_hold u(.ui_in({csn,mosi,sck,1'b0,arm,mark,2'b00}),.uo_out(uo),.uio_in(cnt),.uio_out(uio),.uio_oe(oe),.ena(1'b1),.clk(clk),.rst_n(rst_n));
 integer f,x,i,thr,rounds,shots,s,r,want,got,bad=0,held=0,badlen=0; reg [7:0] c [0:255]; reg [8*200-1:0] name; realtime t0;
 task wr(input [6:0] a,input [7:0] d); reg [15:0] w; begin w={1'b1,a,d}; csn=0; #200; for(i=15;i>=0;i=i-1) begin mosi=w[i]; #100 sck=1; #100 sck=0; end #200 csn=1; #200; end endtask
 initial begin `ifdef SDF $sdf_annotate(`SDF,u); `endif
  if(!$value$plusargs("vec=%s",name)) $finish; f=$fopen(name,"r"); x=$fscanf(f,"%h %h %h",thr,rounds,shots); #105 rst_n=1; #500;
  wr(18,thr[7:0]); wr(3,8'hC4); wr(4,8'h09); wr(5,8'd200); wr(0,8'h01);                 // 2500 clocks: 50 rounds of 1 us, the library's default hold
  for(s=0;s<shots;s=s+1) begin x=$fscanf(f,"%h",want); for(r=0;r<rounds;r=r+1) x=$fscanf(f,"%h",c[r]);
   arm=1; #200; got=255; for(r=0;r<rounds;r=r+1) begin cnt=c[r]; #100 mark=1; #100 mark=0; #300; if(hold&&got==255) begin got=r; t0=$realtime; end #500; end
   cnt=0; if(got!=want) begin bad=bad+1; if(bad<6) $display("  shot %0d: library %0d, chip %0d",s,want,got); end
   if(got!=255) begin held=held+1; while(hold) @(posedge clk); if($realtime-t0<49600||$realtime-t0>50000) badlen=badlen+1; end
   arm=0; #200; end
  $display("%s  %0d shots: the chip held %0d, disagreed with the library on %0d, and got the length wrong on %0d",bad||badlen||!held?"FAIL":"PASS",shots,held,bad,badlen); $finish; end endmodule

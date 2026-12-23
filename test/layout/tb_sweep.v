`timescale 1ns/1ps
// Fine sweep of the gap on the finished layout (or the plain design): every result, for plotting and error counting.
`ifndef OUT
 `define OUT "/tmp/sweep.txt"
`endif
module tb; reg clk=0,rst_n=0; always #10 clk=~clk; reg x=0,y=0,cal=0; wire [7:0] uo,uio,oe; reg sck=0,mosi=0,csn=1; wire miso=uo[6];
 tt_um_herald_hold u(.ui_in({csn,mosi,sck,3'b000,y,x}),.uo_out(uo),.uio_in(8'h0),.uio_out(uio),.uio_oe(oe),.ena(1'b1),.clk(clk),.rst_n(rst_n));
 integer i,k,f; real g; reg [7:0] rd; reg [12:0] gg; reg [14:0] tp;
 task xfer(input w,input [6:0] a,input [7:0] d); reg [15:0] q; begin q={w,a,d}; csn=0; #200; for(i=15;i>=0;i=i-1) begin mosi=q[i]; #100 sck=1; #50 rd={rd[6:0],miso}; #50 sck=0; end #200 csn=1; #200; end endtask
 initial begin
`ifdef GL
  $sdf_annotate(`SDF,u);
`else
  for(i=0;i<15;i=i+1) u.tdc.d[i]=0.049;
`endif
  f=$fopen(`OUT); #105 rst_n=1; #500; for(k=0;k<1200;k=k+1) begin g=k*0.005; #(3+(k%7)); x=1; #(g) y=1; #40 x=0;y=0; #900;
   xfer(0,10,0); gg[7:0]=rd; xfer(0,11,0); gg[12:8]=rd[4:0]; xfer(0,12,0); tp[7:0]=rd; xfer(0,13,0); tp[14:8]=rd[6:0]; $fdisplay(f,"%0.3f %0d %b",g,gg,tp); end $fclose(f); $finish; end endmodule

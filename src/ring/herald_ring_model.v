`timescale 1ns/1ps
// What the hand-drawn ring does, for simulation only. DLY is one gate delay, from the extracted layout.
module herald_ring (output wire [14:0] n, input wire [7:0] s, input wire en
`ifdef USE_POWER_PINS
  , inout wire VPWR, inout wire VGND
`endif
);
`ifndef RING_DLY
  `define RING_DLY 0.083
`endif
  real d[0:14]; integer k; initial for(k=0;k<15;k=k+1) d[k]=`RING_DLY;   // the test bench may give every gate its own delay
  reg [14:0] m; initial m=15'h5555; assign n=m; genvar i;
  always @(en or n[14]) m[0] <= #(d[0]) ~(en&n[14]);
  generate for(i=1;i<15;i=i+1) begin:g always @(n[i-1]) m[i] <= #(d[i]) ~n[i-1]; end endgenerate
endmodule

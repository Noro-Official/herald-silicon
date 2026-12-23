`default_nettype none
`timescale 1ns/1ps
// Measures the time from `start` to `stop` with a ring of 15 gates. One lap is 30 gate delays.
//   fine part:   `stop` photographs all 15 nodes at once, which shows how far round the edge had got (0 to 29)
//   coarse part: a ripple counter counts laps
// Both inputs must stay high until `clr`. Read the outputs only after the ring has stopped (at most two laps after `stop`).
//
// The ring is switched off only while its last node is low. At that moment the first gate ignores the switch, so stopping it can never
// make a short stray pulse. The price is that the final lap count is one or two more than the laps finished at `stop`.
// `lsb` says whether the lap was odd or even when `stop` came, which settles it. See decode.v.
`ifdef SIM
  `ifndef CQ
    `define CQ #0.15
  `endif
`else
  `define CQ
`endif
module ring_tdc (input wire start, stop, clr, output reg [14:0] taps, output reg lsb, output wire [7:0] laps, output wire done);
  wire [2:0] shot; c_shutter sh(.a(stop),.y(shot));
  wire [14:0] n; reg halt; wire run=~halt; reg [7:0] c; reg odd; genvar i;
`ifdef SIM
  real d[0:14]; integer k; initial for(k=0;k<15;k=k+1) d[k]=0.045;       // the test bench may give every gate its own delay
  reg [14:0] m; initial m=15'h5555; assign n=m;
  always @(start or run or n[14]) m[0] <= #(d[0]) ~(start&run&n[14]);
  generate for(i=1;i<15;i=i+1) begin:g always @(n[i-1]) m[i] <= #(d[i]) ~n[i-1]; end endgenerate
`else
  c_nand3 u0(.a(start),.b(run),.c(n[14]),.y(n[0]));
  generate for(i=1;i<15;i=i+1) begin:g c_inv u(.a(n[i-1]),.y(n[i])); end endgenerate
`endif
  always @(negedge n[14] or posedge clr) if(clr) halt<=`CQ 1'b0; else if(shot[2]) halt<=`CQ 1'b1;
  generate for(i=0;i<15;i=i+1) begin:t always @(posedge shot[i%3] or posedge clr) if(clr) taps[i]<=1'b0; else taps[i]<=n[i]; end endgenerate
  always @(posedge shot[2] or posedge clr) if(clr) lsb<=1'b0; else lsb<=odd;
  // Odd or even lap. It switches at step 20 of each lap, long before the next lap's steps 11 to 20, the only place where it is used.
  always @(posedge n[4] or posedge clr) if(clr) odd<=`CQ 1'b0; else odd<=`CQ ~odd;
  // ripple counter: only the first bit has to keep up with the ring
  always @(posedge n[14] or posedge clr) if(clr) c[0]<=`CQ 1'b0; else c[0]<=`CQ ~c[0];
  generate for(i=1;i<8;i=i+1) begin:r always @(negedge c[i-1] or posedge clr) if(clr) c[i]<=`CQ 1'b0; else c[i]<=`CQ ~c[i]; end endgenerate
  assign laps=c; assign done=halt;
endmodule

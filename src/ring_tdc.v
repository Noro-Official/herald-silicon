`default_nettype none
`timescale 1ns/1ps
// Measures the time from `start` to `stop` with a hand-drawn ring of 15 gates. One lap is 30 gate delays.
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
module ring_tdc (input wire start, stop, clr, input wire [7:0] tune, output wire [14:0] taps, output reg lsb, output wire [7:0] laps, output wire done);
  wire [2:0] shot; c_shutter sh(.a(stop),.y(shot));
  wire [14:0] n; reg halt; wire run=~halt; wire [7:0] c; wire odd; genvar i;
  // the hand-drawn ring: src/ring. `tune` is one-hot and sets the trade between speed and immunity to supply noise
  herald_ring ring(.n(n),.s(tune),.en(start&run));
  always @(negedge n[14] or posedge clr) if(clr) halt<=`CQ 1'b0; else if(shot[2]) halt<=`CQ 1'b1;
  generate for(i=0;i<15;i=i+1) begin:t photo_ff p(.shot(shot[i%3]),.clr(clr),.d(n[i]),.q(taps[i])); end endgenerate
  always @(posedge shot[2] or posedge clr) if(clr) lsb<=1'b0; else lsb<=odd;
  // Odd or even lap. It switches at step 20 of each lap, long before the next lap's steps 11 to 20, the only place where it is used.
  toggle_ff to(.ck(n[4]),.clr(clr),.q(odd));
  // ripple counter: only the first bit has to keep up with the ring
  toggle_ff t0(.ck(n[14]),.clr(clr),.q(c[0]));
  generate for(i=1;i<8;i=i+1) begin:r toggle_ff t(.ck(~c[i-1]),.clr(clr),.q(c[i])); end endgenerate
  assign laps=c; assign done=halt;
endmodule

// One flip-flop of the photograph. A named library cell, so that the layout script can keep it next to the ring.
(* keep_hierarchy *) module photo_ff (input wire shot, clr, d, output wire q);
`ifdef SIM
  reg s; always @(posedge shot or posedge clr) if(clr) s<=1'b0; else s<=d; assign q=s;
`else
  (* keep *) sg13cmos5l_dfrbpq_1 u(.CLK(shot),.RESET_B(~clr),.D(d),.Q(q));
`endif
endmodule

// One bit that flips on every rising edge of its own clock.
module toggle_ff (input wire ck, clr, output reg q);
  always @(posedge ck or posedge clr) if(clr) q<=`CQ 1'b0; else q<=`CQ ~q;
endmodule

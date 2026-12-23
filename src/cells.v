`default_nettype none
`timescale 1ns/1ps
// The shutter: one buffer feeds three equal ones, and each of those takes the photograph for at most six flip-flops. The library allows
// eight loads per gate; with more, the layout tool adds its own buffers and the flip-flops no longer fire together.
// The delay cell in front makes `stop` arrive after `start` even when the two hits are simultaneous. Without it the photograph could be
// taken before the ring moves, and the smallest gaps would all read zero. The self-test measures the delay and removes it.
(* keep_hierarchy *) module c_shutter (input wire a, output wire [2:0] y);
`ifdef SIM
  assign #0.4 y = {3{a}};
`else
  wire m, w; (* keep *) sg13cmos5l_dlygate4sd3_1 d(.A(a),.X(w)); (* keep *) sg13cmos5l_buf_8 r(.A(w),.X(m));
  (* keep *) sg13cmos5l_buf_8 l0(.A(m),.X(y[0])); (* keep *) sg13cmos5l_buf_8 l1(.A(m),.X(y[1])); (* keep *) sg13cmos5l_buf_8 l2(.A(m),.X(y[2]));
`endif
endmodule

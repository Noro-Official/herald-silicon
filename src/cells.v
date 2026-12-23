`default_nettype none
`timescale 1ns/1ps
// The gates of the delay ring. In silicon they are named library cells, so that synthesis leaves them alone.
// In simulation they are gates with a delay (DLY, in ns), so that different chips and temperatures can be tried.
(* keep_hierarchy *) module c_inv #(parameter real DLY=0.045) (input wire a, output wire y);
`ifdef SIM
  assign #(DLY) y = ~a;
`else
  (* keep *) sg13cmos5l_inv_1 u(.A(a),.Y(y));
`endif
endmodule
(* keep_hierarchy *) module c_nand3 #(parameter real DLY=0.045) (input wire a, b, c, output wire y);
`ifdef SIM
  assign #(DLY) y = ~(a&b&c);
`else
  (* keep *) sg13cmos5l_nand3_1 u(.A(a),.B(b),.C(c),.Y(y));
`endif
endmodule
// The shutter: one buffer feeds three equal ones, and each of those takes the photograph for at most six flip-flops. The library allows
// eight loads per gate; with more, the layout tool adds its own buffers and the flip-flops no longer fire together.
(* keep_hierarchy *) module c_shutter (input wire a, output wire [2:0] y);
`ifdef SIM
  assign y = {3{a}};
`else
  wire m; (* keep *) sg13cmos5l_buf_8 r(.A(a),.X(m));
  (* keep *) sg13cmos5l_buf_8 l0(.A(m),.X(y[0])); (* keep *) sg13cmos5l_buf_8 l1(.A(m),.X(y[1])); (* keep *) sg13cmos5l_buf_8 l2(.A(m),.X(y[2]));
`endif
endmodule

`default_nettype none
`timescale 1ns/1ps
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

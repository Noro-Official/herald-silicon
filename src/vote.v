`default_nettype none
`timescale 1ns/1ps
// Storage that survives radiation. Every bit is kept in three flip-flops and read by majority vote. The voted value is written back on
// every clock, so a flipped copy is repaired 20 ns later. layout/spread.py keeps the three copies of a bit apart on the chip.

// One flip-flop, as a named library cell: synthesis cannot merge the copies, and the layout script can find them.
(* keep_hierarchy *) module ff_copy (input wire clk, rn, d, output wire q);
`ifdef SIM
  reg s; always @(posedge clk or negedge rn) if(~rn) s<=1'b0; else s<=d; assign q=s;
`else
  (* keep *) sg13cmos5l_dfrbpq_1 u(.CLK(clk),.RESET_B(rn),.D(d),.Q(q));
`endif
endmodule

// Two out of three. Built this way the output cannot glitch: not when one input flips, and not when all three change one after another.
(* keep_hierarchy *) module vote3 (input wire a, b, c, output wire y);
`ifdef SIM
  assign y=(a&b)|(b&c)|(a&c);
`else
  wire p, q, r; (* keep *) sg13cmos5l_nand2_1 g0(.A(a),.B(b),.Y(p)); (* keep *) sg13cmos5l_nand2_1 g1(.A(b),.B(c),.Y(q));
  (* keep *) sg13cmos5l_nand2_1 g2(.A(a),.B(c),.Y(r)); (* keep *) sg13cmos5l_nand3_1 g3(.A(p),.B(q),.C(r),.Y(y));
`endif
endmodule

// A register of W voted bits. `d` must be the present value whenever nothing is to change.
module safe_reg #(parameter W=1) (input wire clk, rn, input wire [W-1:0] d, output wire [W-1:0] q);
`ifdef FORMAL
  // Radiation: on every clock, in every bit, any one of the three copies may be wrong.
  (* anyseq *) reg [W-1:0] hit, who; reg [W-1:0] c0, c1, c2;
  always @(posedge clk) begin c0<=d^(hit&who); c1<=d^(hit&~who); end
  (* anyseq *) reg [W-1:0] hit2; always @(posedge clk) c2<=d^(hit2&~hit);
  assign q=(c0&c1)|(c1&c2)|(c0&c2);
`else
  genvar i; generate for(i=0;i<W;i=i+1) begin:b wire [2:0] c;
    ff_copy c0(.clk(clk),.rn(rn),.d(d[i]),.q(c[0])); ff_copy c1(.clk(clk),.rn(rn),.d(d[i]),.q(c[1])); ff_copy c2(.clk(clk),.rn(rn),.d(d[i]),.q(c[2]));
    vote3 v(.a(c[0]),.b(c[1]),.c(c[2]),.y(q[i])); end endgenerate
`endif
endmodule

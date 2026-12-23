// Interface of the hand-drawn delay ring (ring/draw.py). The tools place it as one block.
(* blackbox *) module herald_ring (output wire [14:0] n, input wire [7:0] s, input wire en
`ifdef USE_POWER_PINS
  , inout wire VPWR, inout wire VGND
`endif
);
endmodule

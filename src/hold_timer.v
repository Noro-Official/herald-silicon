`default_nettype none
// One hold timer. The output goes high the clock after `req` and falls after `len` clocks, or HARD_MAX if that is less, or at once on
// `drop`. A request during a hold is ignored: it can neither extend nor restart it.
(* keep_hierarchy *) module hold_timer #(parameter [13:0] HARD_MAX=14'd10000) (input wire clk, rst, req, drop, input wire [13:0] len,
`ifdef FORMAL
  input wire [14:0] flip,       // radiation: any bits may change on any clock
  output wire [13:0] f_left,
`endif
  output reg hold);
  reg [13:0] left;
`ifdef FORMAL
  assign f_left=left;
`endif
  wire [13:0] n=(len>HARD_MAX)?HARD_MAX:len; reg h; reg [13:0] l;
  always @* begin h=hold; l=left;
    if(rst|drop) begin h=0; l=0; end
    else if(hold) begin if(left<=14'd1 || left>HARD_MAX) begin h=0; l=0; end else l=left-14'd1; end
    else if(req && n!=0) begin h=1; l=n; end end
`ifdef FORMAL
  always @(posedge clk) {hold,left} <= {h,l}^flip;
`else
  always @(posedge clk) {hold,left} <= {h,l};
`endif
endmodule

// Two separate timers whose outputs must agree. A particle that upsets either one can only make the hold end early or not start.
// It can never start a hold alone, or make one longer. For a stop signal, failing short is the safe direction.
module hold_pair #(parameter [13:0] HARD_MAX=14'd10000) (input wire clk, rst, req, drop, input wire [13:0] len,
`ifdef FORMAL
  input wire [14:0] flip, output wire f_ha, f_hb, output wire [13:0] f_la, f_lb,
`endif
  output wire hold, output wire disagree);
  wire a,b;
`ifdef FORMAL
  assign f_ha=a; assign f_hb=b;
  hold_timer #(.HARD_MAX(HARD_MAX)) ta(.clk(clk),.rst(rst),.req(req),.drop(drop),.len(len),.flip(flip),.f_left(f_la),.hold(a));
  hold_timer #(.HARD_MAX(HARD_MAX)) tb(.clk(clk),.rst(rst),.req(req),.drop(drop),.len(len),.flip(15'd0),.f_left(f_lb),.hold(b));
`else
  hold_timer #(.HARD_MAX(HARD_MAX)) ta(.clk(clk),.rst(rst),.req(req),.drop(drop),.len(len),.hold(a));
  hold_timer #(.HARD_MAX(HARD_MAX)) tb(.clk(clk),.rst(rst),.req(req),.drop(drop),.len(len),.hold(b));
`endif
  (* keep *) wire y=a&b; assign hold=y; assign disagree=a^b;
endmodule

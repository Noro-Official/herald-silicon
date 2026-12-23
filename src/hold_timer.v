`default_nettype none
// One hold timer. The output goes high the clock after `req` and falls after `len` clocks, or HARD_MAX if that is less, or at once on
// `drop`. A request during a hold is ignored: it can neither extend nor restart it.
(* keep_hierarchy *) module hold_timer (input wire clk, rst, req, drop, voted, input wire [13:0] len,
`ifdef FORMAL
  input wire [14:0] flip,       // radiation: any bits may change on any clock
  output wire [13:0] f_left,
`endif
  output wire hold);
  localparam [13:0] HARD_MAX=14'd10000;    // fixed in silicon: 200 us at 50 MHz
  wire [13:0] left; wire [13:0] n=(len>HARD_MAX)?HARD_MAX:len; reg h; reg [13:0] l;
  always @* begin h=hold; l=left;
    if(rst|drop|(hold&~voted)) begin h=0; l=0; end      // running alone means this timer is wrong: stop at once
    else if(hold) begin if(left<=14'd1 || left>HARD_MAX) begin h=0; l=0; end else l=left-14'd1; end
    else if(req && n!=0) begin h=1; l=n; end end
`ifdef FORMAL
  reg [14:0] s; always @(posedge clk) s <= {h,l}^flip; assign {hold,left}=s; assign f_left=left;
`else
  wire [14:0] d, q; assign d={h,l}; assign {hold,left}=q;
  genvar i; generate for(i=0;i<15;i=i+1) begin:b ff_copy c(.clk(clk),.rn(1'b1),.d(d[i]),.q(q[i])); end endgenerate
`endif
endmodule

// Three separate timers and a majority vote. Whatever radiation does to any one of them, the hold keeps its exact length.
// A timer that is left running alone stops one clock later, so a hidden error cannot wait for a second one. Each has its own hard limit. The timers sit apart on the chip, so that one particle cannot reach two of them.
module hold_vote (input wire clk, rst, req, drop, input wire [13:0] len,
`ifdef FORMAL
  input wire [44:0] flip, output wire [2:0] f_h, output wire [41:0] f_l,
`endif
  output wire hold, output wire disagree);
  wire [2:0] h; genvar i;
`ifdef FORMAL
  assign f_h=h; generate for(i=0;i<3;i=i+1) begin:t
    hold_timer u(.clk(clk),.rst(rst),.req(req),.drop(drop),.voted(hold),.len(len),.flip(flip[15*i+:15]),.f_left(f_l[14*i+:14]),.hold(h[i])); end endgenerate
  assign hold=(h[0]&h[1])|(h[1]&h[2])|(h[0]&h[2]);
`else
  generate for(i=0;i<3;i=i+1) begin:t hold_timer u(.clk(clk),.rst(rst),.req(req),.drop(drop),.voted(hold),.len(len),.hold(h[i])); end endgenerate
  vote3 v(.a(h[0]),.b(h[1]),.c(h[2]),.y(hold));
`endif
  assign disagree=(h!=3'd0)&(h!=3'd7);
endmodule

`default_nettype none
// The second way to start a hold: too many syndrome detection events in two neighbouring rounds. Same rule as DetectionCountTrigger in the
// breakwater library (window of 2 rounds). The control computer puts one round's count on `count` and then gives the round mark.
module syndrome (input wire clk, rst, arm, mark, enable, input wire [7:0] count, input wire [7:0] threshold,
`ifdef FORMAL
  output wire [7:0] f_last,
`endif
  output wire req);
  reg [7:0] last; wire [8:0] sum={1'b0,count}+{1'b0,last};
  always @(posedge clk) if(rst|~arm) last<=8'd0; else if(mark) last<=count;         // disarming forgets the last round
`ifdef FORMAL
  assign f_last=last;
`endif
  safe_reg #(1) r(.clk(clk),.rn(1'b1),.d(~rst&mark&enable&(threshold!=8'd0)&(sum>={1'b0,threshold})),.q(req));   // threshold 0: switched off
endmodule

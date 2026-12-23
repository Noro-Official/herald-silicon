`default_nettype none
// The second way to start a hold: too many syndrome detection events in two neighbouring rounds. Same rule as DetectionCountTrigger in the
// breakwater library (window of 2 rounds). The control computer puts one round's count on `count` and then gives the round mark.
// The last count is stored with a parity bit. If a particle flips any one of those nine bits, the parity is wrong and the old count is
// ignored: the chip may miss a burst, but never invents one.
module syndrome (input wire clk, rst, arm, mark, enable, input wire [7:0] count, input wire [7:0] threshold,
`ifdef FORMAL
  input wire [8:0] flip, output wire [8:0] f_last,
`endif
  output wire req);
  reg [8:0] last; wire good=~^last; wire [8:0] sum={1'b0,count}+{1'b0,last[7:0]&{8{good}}};
  reg [8:0] n; always @* if(rst|~arm) n=9'd0; else if(mark) n={^count,count}; else n=last;          // disarming forgets the last round
`ifdef FORMAL
  always @(posedge clk) last<=n^flip; assign f_last=last;
`else
  always @(posedge clk) last<=n;
`endif
  safe_reg #(1) r(.clk(clk),.rn(1'b1),.d(~rst&mark&enable&(threshold!=8'd0)&(sum>={1'b0,threshold})),.q(req));   // threshold 0: switched off
endmodule

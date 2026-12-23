// The syndrome trigger against its definition: fire when this round's count plus the last round's reaches the threshold.
// Radiation may flip any one bit of the stored count, once between two round marks, at any time.
module syndrome_props (input wire clk, rst, arm, mark, enable, input wire [7:0] count, threshold, input wire [8:0] flip); wire req; wire [8:0] l;
  syndrome u(clk,rst,arm,mark,enable,count,threshold,flip,l,req);
  reg past=0, hit=0; reg [7:0] prev=0; reg [8:0] err=0; wire load=rst|!arm|mark;
  always @* begin assume((flip&(flip-9'd1))==0); assume(flip==0||load||!hit); end
  always @(posedge clk) begin past<=1; if(!past) assume(rst); if(rst|!arm) prev<=0; else if(mark) prev<=count;
    err<=load?flip:err^flip; hit<=load?(flip!=0):hit|(flip!=0);
    if(past) begin h1: assert(l==({^prev,prev}^err)); h2: assert((err&(err-9'd1))==0&&hit==(err!=0));
      if(!$past(hit)) a_rule: assert(req==($past(mark&enable&!rst)&&$past(threshold)!=0&&{1'b0,$past(count)}+{1'b0,$past(prev)}>={1'b0,$past(threshold)}));
      a_never: assert(!req||($past(mark&enable&!rst)&&$past(threshold)!=0&&{1'b0,$past(count)}+{1'b0,$past(prev)}>={1'b0,$past(threshold)})); end end   // no flip starts a hold
endmodule

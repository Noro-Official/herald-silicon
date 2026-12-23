// The syndrome trigger against its definition: fire when this round's count plus the last round's reaches the threshold.
module syndrome_props (input wire clk, rst, arm, mark, enable, input wire [7:0] count, threshold); wire req; wire [7:0] l;
  syndrome u(clk,rst,arm,mark,enable,count,threshold,l,req);
  reg past=0; reg [7:0] prev=0; always @(posedge clk) begin past<=1; if(!past) assume(rst); if(rst|!arm) prev<=0; else if(mark) prev<=count;
    if(past) begin h: assert(l==prev);
      a_rule: assert(req==($past(mark&enable&!rst)&&$past(threshold)!=0&&{1'b0,$past(count)}+{1'b0,$past(prev)}>={1'b0,$past(threshold)})); end end
endmodule

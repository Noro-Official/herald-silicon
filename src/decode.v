`default_nettype none
// Turns the ring's photograph and lap count into one number, in gate delays. Counting ones instead of looking for the edge means that a
// node caught in the middle of switching costs at most one step.
module decode (input wire [14:0] taps, input wire lsb, input wire [7:0] laps, output wire [4:0] pos, output wire [12:0] gap);
  wire [14:0] x=taps^15'h5555; reg [3:0] ones; integer i;                       // 1 = this node has switched an odd number of times
  always @* begin ones=0; for(i=0;i<15;i=i+1) ones=ones+{3'd0,x[i]}; end
  assign pos = x[14] ? 5'd30-{1'b0,ones} : {1'b0,ones};                        // second half of a lap : first half
  // The ring stops at the end of a lap. Early in a lap that adds one to the count, late in a lap two. Near the middle it could be either,
  // so there the odd-or-even flag decides.
  wire [7:0] a=laps-8'd1, b=laps-8'd2; wire [7:0] full = (pos<5'd11) ? a : (pos>5'd20) ? b : (a[0]==lsb) ? a : b;
  assign gap = {full,5'd0}-{4'd0,full,1'b0}+{8'd0,pos};                       // full*30 + pos
endmodule

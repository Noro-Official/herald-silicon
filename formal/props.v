// The hold, seen from outside, with one of its two timers being hit by radiation on any clock.
module props (input wire clk, rst, req, drop, input wire [13:0] len, input wire [14:0] flip);
  parameter [13:0] M=14'd10000; wire hold,dis,ha,hb; wire [13:0] la,lb; hold_pair #(.HARD_MAX(M)) u(clk,rst,req,drop,len,flip,ha,hb,la,lb,hold,dis);
  reg past=0; reg [14:0] run=0; reg [13:0] want=0; wire [13:0] n=(len>M)?M:len;
  always @(posedge clk) begin past<=1; if(!past) assume(rst);
    run <= hold ? run+1 : 0; if(req&!hb&!rst&!drop) want<=n;
    if(past) begin
      a_max:   assert(!hold || run<M);                                   // never longer than the hard limit
      a_len:   assert(!hold || run<want);                                // never longer than it was asked for
      h_b:     assert(!hb || (lb>=1 && lb<=want && want<=M));   // helper facts for the induction
      h_run:   assert(!hold || run+lb<=want);
      a_cause: assert(!(hold&!$past(hold)) || $past(hb) || ($past(req)&!$past(rst)&!$past(drop)));   // no hold without a request
      a_drop:  assert(!$past(drop|rst) || !hold); end end
endmodule
module props_clean (input wire clk, rst, req, drop, input wire [13:0] len);   // no radiation: exact length
  parameter [13:0] M=14'd10000; wire hold,dis,ha,hb; wire [13:0] la,lb; hold_pair #(.HARD_MAX(M)) u(clk,rst,req,drop,len,15'd0,ha,hb,la,lb,hold,dis);
  reg past=0; reg [14:0] run=0; reg [13:0] want=0; wire [13:0] n=(len>M)?M:len; reg cut=0;
  always @(posedge clk) begin past<=1; if(!past) assume(rst); run<=hold?run+1:0; if(req&!hold) want<=n;
    if(past) begin a_same: assert(ha==hb&&la==lb&&!dis); a_exact: assert(!hold||run+lb==want); a_live: assert(!hold||(lb!=0&&want<=M&&run<M));
      a_starts: assert(!($past(req)&!$past(hold)&!$past(rst|drop)&$past(n)!=0)||hold);
      a_ends: assert(!($past(hold)&!hold)||$past(rst|drop)||$past(run)+1==$past(want)); end end
endmodule

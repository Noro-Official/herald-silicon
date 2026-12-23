// The hold, seen from outside, while radiation flips any bits of any one of the three timers on every clock.
module props (input wire clk, rst, req, drop, input wire [13:0] len, input wire [44:0] flip);
  localparam [13:0] M=14'd10000; wire hold,dis; wire [2:0] h; wire [41:0] l; hold_vote u(clk,rst,req,drop,len,flip,h,l,hold,dis);
  (* anyconst *) reg [1:0] bad;                                          // which timer is being hit: 0, 1, 2, or 3 for none
  wire [1:0] i=(bad==0)?2'd1:2'd0, j=(bad==2||bad==3||bad==0)?((bad==2)?2'd1:2'd2):2'd2;   // the two that are not
  wire hi=h[i], hj=h[j]; wire [13:0] li=l[14*i+:14], lj=l[14*j+:14];
  reg past=0; reg [14:0] run=0; reg [13:0] want=0; wire [13:0] n=(len>M)?M:len;
  always @* begin assume(bad==0||flip[14:0]==0); assume(bad==1||flip[29:15]==0); assume(bad==2||flip[44:30]==0); end
  always @(posedge clk) begin past<=1; if(!past) assume(rst); run<=hold?run+1:0; if(req&!hold) want<=n;
    if(past) begin a_same: assert(hi==hj&&li==lj&&hold==hi); a_exact: assert(!hold||run+li==want); a_live: assert(!hold||(li!=0&&want<=M&&run<M));
      a_max: assert(!hold||run<M);                                                            // never longer than the hard limit
      a_drop: assert(!$past(drop|rst)||!hold);
      a_cause: assert(!(hold&!$past(hold))||($past(req)&!$past(rst|drop)));                      // no hold without a request
      a_starts: assert(!($past(req)&!$past(hold)&!$past(rst|drop)&$past(n)!=0)||hold);           // every request is answered
      a_ends: assert(!($past(hold)&!hold)||$past(rst|drop)||$past(run)+1==$past(want));          // and the length is exact
      h_all: assert(bad!=3||(h[1]==hi&&l[27:14]==li)); a_heal: assert($past(hold|req)||$past(flip)!=0||h==0);                                  // a wrong timer does not stay wrong
      a_told: assert(bad!=3||!dis); end end
endmodule

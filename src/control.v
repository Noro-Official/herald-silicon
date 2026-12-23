`default_nettype none
// One event at a time: wait for a first hit, wait for the second or give up, let the ring settle, decide, clear.
module control (input wire clk, rst, input wire first, second, done,        // straight from the hit latches and the ring
  input wire [12:0] gap, input wire [9:0] window, input wire mark, input wire [9:0] cutoff, input wire enable, cal,
  output wire giveup, clr, output wire req, output reg ev_pair, ev_single, ev_refused, output wire busy);
  localparam IDLE=0, WAIT=1, SETTLE=2, DECIDE=3, CLEAR=4;
  // Everything that decides whether a hold starts is kept in voted storage: a present value and the next one (n_).
  wire [1:0] f, s; wire [2:0] st; wire [3:0] t; wire [9:0] age; wire seen;
  reg [1:0] n_f, n_s; reg [2:0] n_st; reg [3:0] n_t; reg [9:0] n_age; reg n_seen, n_giveup, n_clr, n_req, pair, single, refused;
  safe_reg #(25) r(.clk(clk),.rn(1'b1),.d({n_giveup,n_clr,n_req,n_f,n_s,n_st,n_t,n_age,n_seen}),.q({giveup,clr,req,f,s,st,t,age,seen}));
  // Time since the last round mark. It stops at the top, so a missing mark closes the window for good.
  always @* begin n_age=age; n_seen=seen; if(rst) begin n_age=0; n_seen=0; end else if(mark) begin n_age=0; n_seen=1; end else if(~&age) n_age=age+10'd1; end
  wire open = seen & (age<cutoff) & ~&age;
  wire near = gap<={3'd0,window};
  assign busy = st!=IDLE;
  always @* begin n_f={f[0],first}; n_s={s[0],second}; n_st=st; n_t=t; n_giveup=giveup; n_clr=clr; n_req=0; pair=0; single=0; refused=0;
    if(rst) begin n_st=CLEAR; n_t=0; n_giveup=0; n_clr=1; n_f=0; n_s=0; end
    else case(st)
      IDLE: begin n_t=0; if(f[1]) n_st=WAIT; end
      WAIT: begin n_t=t+4'd1; if(s[1]) begin n_st=SETTLE; n_t=0; end else if(t==4'd4) begin n_st=SETTLE; n_t=0; n_giveup=1; end end
      SETTLE: begin n_t=t+4'd1; if(t==4'd6) n_st=DECIDE; end               // 120 ns: two laps and the ripple counter need far less
      DECIDE: begin n_st=CLEAR; n_t=0; n_clr=1;
        if(giveup|~near) single=1;
        else begin pair=1; if(enable&~cal) begin if(open) n_req=1; else refused=1; end end end
      default: begin n_t=t+4'd1; n_giveup=0; if(t==4'd4) n_clr=0; if(t==4'd8) n_st=IDLE; if(t==4'd3) begin n_f=0; n_s=0; end end
    endcase end
  always @(posedge clk) begin ev_pair<=pair; ev_single<=single; ev_refused<=refused; end
  wire _unused=done;
`ifdef FORMAL
  reg past=0; reg [5:0] life=0; reg fired=0; always @(posedge clk) begin past<=1; if(!past) assume(rst);
    if(rst|st==IDLE) begin life<=0; end else life<=life+1; if(rst|st==IDLE) fired<=0; else if(req) fired<=1;
    if(past) begin
      a_state: assert(st<=CLEAR);
      a_ends:  assert(life<=6'd40);                                            // every event finishes within 40 clocks (0.8 us)
      a_help1: assert(st!=WAIT||(life<=t&&t<=4)); a_help2: assert(st!=SETTLE||(life<=16+t&&t<=6)); a_help3: assert(st!=DECIDE||life<=23); a_help4: assert(st!=CLEAR||(life<=24+t&&t<=8));
      a_once:  assert(!(req&fired)); a_oncehelp: assert(!fired||st==CLEAR||st==IDLE); a_reqst: assert(!req||(st==CLEAR&&t==0)); a_f2: assert(!fired||st==IDLE||t>0);
      if(req) begin a_late: assert($past(open)); a_on: assert($past(enable)&!$past(cal)); a_win: assert($past(gap)<=$past({3'd0,window})&!$past(giveup)); end
      a_told:  assert(!($past(st)==DECIDE&!$past(rst)) || (ev_pair^ev_single));        // every event is counted exactly once
    end end
`endif
endmodule

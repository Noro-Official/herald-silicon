`default_nettype none
// One event at a time: wait for a first hit, wait for the second or give up, let the ring settle, decide, clear.
module control (input wire clk, rst, input wire first, second, done,        // straight from the hit latches and the ring
  input wire [12:0] gap, input wire [9:0] window, input wire mark, input wire [9:0] cutoff, input wire enable, cal,
  output reg giveup, clr, output reg req, output reg ev_pair, ev_single, ev_refused, output wire busy);
  reg [1:0] f, s; reg [2:0] st; reg [3:0] t; localparam IDLE=0, WAIT=1, SETTLE=2, DECIDE=3, CLEAR=4;
  // Time since the last round mark. It stops at the top, so a missing mark closes the window for good.
  reg [9:0] age; reg seen; always @(posedge clk) if(rst) begin age<=0; seen<=0; end else if(mark) begin age<=0; seen<=1; end else if(~&age) age<=age+10'd1;
  wire open = seen & (age<cutoff) & ~&age;
  wire near = gap<={3'd0,window};
  assign busy = st!=IDLE;
  always @(posedge clk) begin f<={f[0],first}; s<={s[0],second}; req<=0; ev_pair<=0; ev_single<=0; ev_refused<=0;
    if(rst) begin st<=CLEAR; t<=0; giveup<=0; clr<=1; f<=0; s<=0; end
    else case(st)
      IDLE: begin t<=0; if(f[1]) st<=WAIT; end
      WAIT: begin t<=t+4'd1; if(s[1]) begin st<=SETTLE; t<=0; end else if(t==4'd4) begin st<=SETTLE; t<=0; giveup<=1; end end
      SETTLE: begin t<=t+4'd1; if(t==4'd6) st<=DECIDE; end                 // 120 ns: two laps and the ripple counter need far less
      DECIDE: begin st<=CLEAR; t<=0; clr<=1;
        if(giveup|~near) ev_single<=1;
        else begin ev_pair<=1; if(enable&~cal) begin if(open) req<=1; else ev_refused<=1; end end end
      default: begin t<=t+4'd1; giveup<=0; if(t==4'd4) begin clr<=0; end if(t==4'd8) begin st<=IDLE; end if(t==4'd3) begin f<=0; s<=0; end end
    endcase end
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

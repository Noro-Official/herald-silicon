`default_nettype none
`timescale 1ns/1ps
// Herald on silicon: two particle-detector pulses in, one bounded "hold" signal out.
module tt_um_herald_hold (input wire [7:0] ui_in, output wire [7:0] uo_out, input wire [7:0] uio_in, output wire [7:0] uio_out, output wire [7:0] uio_oe,
  input wire ena, clk, rst_n);
  wire [1:0] up2; safe_reg #(2) rs(.clk(clk),.rn(rst_n),.d({up2[0],1'b1}),.q(up2)); wire rst=~up2[1];
  wire [2:0] cal_gap; wire cal, cal_go, hold_en; wire [9:0] window, cutoff; wire [13:0] len; wire [6:0] addr; reg [7:0] ro;
  // Self-test: two pulses a known number of clocks apart (0 to 7), made by the crystal clock. They measure the ring's real gate delay.
  reg cx, cy; reg [3:0] ct; always @(posedge clk) if(rst|~cal) begin cx<=0; cy<=0; ct<=0; end else begin
    if(cal_go) begin ct<=4'd1; cx<=1; cy<=(cal_gap==0); end else if(ct!=0) begin ct<=ct+4'd1; if(ct=={1'b0,cal_gap}) cy<=1; if(&ct) begin cx<=0; cy<=0; end end end
  wire hx=cal?cx:ui_in[0], hy=cal?cy:ui_in[1];
  // Hit latches catch the rising edge, however short the pulse, and stay set until the event is cleared.
  reg qx, qy, x_first; wire clr, giveup;
  always @(posedge hx or posedge clr) if(clr) qx<=0; else qx<=1; always @(posedge hy or posedge clr) if(clr) qy<=0; else qy<=1;
  always @(posedge qy or posedge clr) if(clr) x_first<=0; else x_first<=qx;
  wire start=qx|qy, stop=(qx&qy)|giveup; wire [14:0] taps; wire lsb, done; wire [7:0] laps; wire [4:0] pos; wire [12:0] gap;
  wire [2:0] tune; wire [7:0] thr; ring_tdc tdc(.tune(8'd1<<tune),.start(start),.stop(stop),.clr(clr),.taps(taps),.lsb(lsb),.laps(laps),.done(done));
  decode dec(.taps(taps),.lsb(lsb),.laps(laps),.pos(pos),.gap(gap));
  wire [2:0] m; safe_reg #(3) mk(.clk(clk),.rn(1'b1),.d({m[1:0],ui_in[2]}),.q(m));   // voted: a false mark would let a late hold through
  wire [1:0] ar, ca; safe_reg #(4) pins(.clk(clk),.rn(1'b1),.d({ar[0],ui_in[3],ca[0],ui_in[4]}),.q({ar,ca}));
  wire en=hold_en&ar[1]&~rst; wire req, ep, es, er, busy, hold, dis;
  control ctl(.clk(clk),.rst(rst),.first(start),.second(stop),.done(done),.gap(gap),.window(window),.mark(m[1]&~m[2]),.cutoff(cutoff),.enable(en),.cal(cal),
    .giveup(giveup),.clr(clr),.req(req),.ev_pair(ep),.ev_single(es),.ev_refused(er),.busy(busy));
  wire sreq; syndrome syn(.clk(clk),.rst(rst),.arm(ar[1]),.mark(m[1]&~m[2]),.enable(en&~cal),.count(uio_in),.threshold(thr),.req(sreq));
  hold_vote hv(.clk(clk),.rst(rst),.req(req|sreq),.drop(~en|ca[1]),.len(len),.hold(hold),.disagree(dis));
  // the ring's result is copied once, five clocks after it stops
  reg [1:0] ss; reg [2:0] w; wire take=(w==3'd4); always @(posedge clk) begin ss<={ss[0],stop}; w<=(~ss[1])?3'd0:(&w)?w:w+3'd1; end
  // results of the last event, and counters that wrap at 256
  reg [12:0] g; reg o, one, up, hq; reg [7:0] np, ns, nr, nh;
  always @(posedge clk) begin hq<=hold;
    if(rst) begin g<=0; o<=0; one<=0; np<=0; ns<=0; nr<=0; nh<=0; up<=0; end
    else begin if(ep|es) one<=es; np<=np+{7'd0,ep}; ns<=ns+{7'd0,es}; nr<=nr+{7'd0,er}; nh<=nh+{7'd0,hold&~hq}; if(dis) up<=1;
      if(take) begin g<=gap; o<=x_first; end end end
  always @* case(addr) 7'd8: ro=8'h48; 7'd9: ro={2'd0,up,hold,en,o,one,busy}; 7'd10: ro=g[7:0]; 7'd11: ro={3'd0,g[12:8]}; 
    7'd14: ro=np; 7'd15: ro=ns; 7'd16: ro=nr; 7'd17: ro=nh; default: ro=8'h00; endcase
  wire miso; spi_regs sr(.clk(clk),.rst(rst),.csn(ui_in[7]),.sck(ui_in[5]),.mosi(ui_in[6]),.miso(miso),.addr(addr),.ro(ro),
    .hold_en(hold_en),.tune(tune),.thr(thr),.cal(cal),.cal_gap(cal_gap),.cal_go(cal_go),.window(window),.len(len),.cutoff(cutoff));
  assign uo_out={busy,miso,dis,er,ep,stop&~giveup,start,hold}; assign uio_out=8'd0; assign uio_oe=8'd0;
  wire _unused=&{ena,pos,1'b0};
endmodule

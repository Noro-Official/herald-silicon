`default_nettype none
// SPI slave, mode 0, 16-bit frames: {write, address[6:0]}, data[7:0], high bit first. SCK at most clk/6. Holds are off after reset.
module spi_regs (input wire clk, rst, input wire csn, sck, mosi, output wire miso, output reg [6:0] addr, input wire [7:0] ro,
  output wire hold_en, cal, output wire [2:0] tune, output wire [7:0] thr, output reg [2:0] cal_gap, output reg cal_go, output wire [9:0] window, output wire [13:0] len, output wire [9:0] cutoff);
  // The settings may have to stay right for hours, so they are kept in voted storage. `v` is what they become.
  reg [46:0] v; safe_reg #(47) keep(.clk(clk),.rn(1'b1),.d(v),.q({thr,tune,hold_en,cal,window,len,cutoff}));
  reg [2:0] c, k; reg [1:0] d; reg [3:0] n; reg [7:0] sh, out; reg wr;
  wire up=k[1]&~k[2], dn=~k[1]&k[2]; assign miso=out[7]; reg [7:0] q;
  always @* case(addr) 7'd0: q={1'b0,cal_gap,2'b0,cal,hold_en}; 7'd1: q=window[7:0]; 7'd2: q={6'd0,window[9:8]}; 7'd3: q=len[7:0]; 7'd4: q={2'd0,len[13:8]};
    7'd5: q=cutoff[7:0]; 7'd6: q={6'd0,cutoff[9:8]}; 7'd7: q={5'd0,tune}; 7'd18: q=thr; default: q=ro; endcase
  wire set=~rst&~c[1]&up&(n==4'd15)&wr; wire [7:0] b={sh[6:0],d[1]};
  always @* begin v={thr,tune,hold_en,cal,window,len,cutoff};
    if(rst) v={8'd0,3'd0,1'b0,1'b0,10'd120,14'd500,10'd0};
    else if(set) case(addr) 7'd0: v[35:34]={b[0],b[1]}; 7'd1: v[31:24]=b; 7'd2: v[33:32]=b[1:0]; 7'd3: v[17:10]=b; 7'd4: v[23:18]=b[5:0];
      7'd5: v[7:0]=b; 7'd6: v[9:8]=b[1:0]; 7'd7: v[38:36]=b[2:0]; 7'd18: v[46:39]=b; default: ; endcase end
  always @(posedge clk) begin c<={c[1:0],csn}; k<={k[1:0],sck}; d<={d[0],mosi}; cal_go<=0;
    if(rst) begin c<=3'b111; k<=0; d<=0; n<=0; sh<=0; out<=0; wr<=0; addr<=0; cal_gap<=0; end
    else if(c[1]) n<=0;
    else begin
      if(up) begin sh<={sh[6:0],d[1]}; n<=n+4'd1;
        if(n==4'd7) begin wr<=sh[6]; addr<={sh[5:0],d[1]}; end
        if(set && addr==7'd0) begin cal_go<=sh[1]; cal_gap<=sh[5:3]; end end
      if(dn) out <= (n==4'd8) ? q : {out[6:0],1'b0}; end end
`ifdef FORMAL
  reg past=0; always @(posedge clk) begin past<=1; if(!past) assume(rst);
    if(past) begin a_keep: assert($past(rst|set) || {thr,tune,hold_en,cal,window,len,cutoff}==$past({thr,tune,hold_en,cal,window,len,cutoff}));   // nothing but a finished write changes a setting
      a_off: assert(!$past(rst) || !hold_en); end end
`endif
endmodule

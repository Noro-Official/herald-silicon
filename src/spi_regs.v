`default_nettype none
// SPI slave, mode 0, 16-bit frames: {write, address[6:0]}, data[7:0], high bit first. SCK at most clk/6. Holds are off after reset.
module spi_regs (input wire clk, rst, input wire csn, sck, mosi, output wire miso, output reg [6:0] addr, input wire [7:0] ro,
  output reg hold_en, cal, output reg [2:0] cal_gap, output reg cal_go, output reg [9:0] window, output reg [13:0] len, output reg [9:0] cutoff);
  reg [2:0] c, k; reg [1:0] d; reg [3:0] n; reg [7:0] sh, out; reg wr;
  wire up=k[1]&~k[2], dn=~k[1]&k[2]; assign miso=out[7]; reg [7:0] q;
  always @* case(addr) 7'd0: q={1'b0,cal_gap,2'b0,cal,hold_en}; 7'd1: q=window[7:0]; 7'd2: q={6'd0,window[9:8]}; 7'd3: q=len[7:0]; 7'd4: q={2'd0,len[13:8]};
    7'd5: q=cutoff[7:0]; 7'd6: q={6'd0,cutoff[9:8]}; default: q=ro; endcase
  always @(posedge clk) begin c<={c[1:0],csn}; k<={k[1:0],sck}; d<={d[0],mosi}; cal_go<=0;
    if(rst) begin c<=3'b111; k<=0; d<=0; n<=0; sh<=0; out<=0; wr<=0; addr<=0; hold_en<=0; cal<=0; cal_gap<=0; window<=10'd200; len<=14'd500; cutoff<=0; end
    else if(c[1]) n<=0;
    else begin
      if(up) begin sh<={sh[6:0],d[1]}; n<=n+4'd1;
        if(n==4'd7) begin wr<=sh[6]; addr<={sh[5:0],d[1]}; end
        if(n==4'd15 && wr) case(addr) 7'd0: begin hold_en<=d[1]; cal<=sh[0]; cal_go<=sh[1]; cal_gap<=sh[5:3]; end
          7'd1: window[7:0]<={sh[6:0],d[1]}; 7'd2: window[9:8]<={sh[0],d[1]}; 7'd3: len[7:0]<={sh[6:0],d[1]}; 7'd4: len[13:8]<={sh[4:0],d[1]};
          7'd5: cutoff[7:0]<={sh[6:0],d[1]}; 7'd6: cutoff[9:8]<={sh[0],d[1]}; default: ; endcase end
      if(dn) out <= (n==4'd8) ? q : {out[6:0],1'b0}; end end
endmodule

create_clock -name clk -period 20 [get_ports clk]
set_clock_uncertainty 0.25 [get_clocks clk]
set_input_delay 4 -clock clk [all_inputs]; set_output_delay 4 -clock clk [all_outputs]
set_driving_cell -lib_cell sg13cmos5l_buf_4 -pin X [all_inputs]; set_load 0.006 [all_outputs]
# hits, the round mark, arm, cancel and SPI arrive at any time; each goes through two flip-flops or a hit latch
set_false_path -from [get_ports {ui_in[*] uio_in[*] ena rst_n}]

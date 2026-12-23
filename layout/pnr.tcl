# Place and route in the official Tiny Tapeout tile frame. usage: TILE=1x1 openroad -exit pnr/pnr.tcl   (from the design folder)
set P ../pdk/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell; set T $::env(TILE); set O pnr/out_$T; file mkdir $O
define_corners fast typ slow
read_liberty -corner fast $P/lib/sg13cmos5l_stdcell_fast_1p32V_m40C.lib
read_liberty -corner typ  $P/lib/sg13cmos5l_stdcell_typ_1p20V_25C.lib
read_liberty -corner slow $P/lib/sg13cmos5l_stdcell_slow_1p08V_125C.lib
read_lef $P/lef/sg13cmos5l_tech.lef; read_lef $P/lef/sg13cmos5l_stdcell.lef
read_verilog pnr/net.v; link_design tt_um_herald_hold
read_def -floorplan_initialize $O/template.def
source pnr/herald.sdc
source pnr/rc.tcl
add_global_connection -net VPWR -pin_pattern {^VDD$} -power; add_global_connection -net VGND -pin_pattern {^VSS$} -ground
set_voltage_domain -name CORE -power VPWR -ground VGND
define_pdn_grid -name g -voltage_domains CORE
add_pdn_stripe -grid g -layer Metal1 -width 0.44 -followpins
add_pdn_stripe -grid g -layer Metal4 -width 2.1 -pitch 50 -offset 10 -spacing 4
add_pdn_connect -grid g -layers {Metal1 Metal4}
pdngen
set_dont_use {*_dlh* *_dll* *_sighold* *lgcp* *ebuf* *einv*}
set_routing_layers -signal Metal2-Metal4 -clock Metal2-Metal4
global_placement -density $::env(DENS) -routability_driven
estimate_parasitics -placement
# hands off the ring and its shutter (LibreLane: RSZ_DONT_TOUCH_RX)
set blk [ord::get_db_block]
foreach x [$blk getInsts] { if {[string match tdc.* [$x getName]]} { $x setDoNotTouch 1 } }
foreach x [$blk getNets] { if {[string match tdc.n* [$x getName]] || [string match tdc.shot* [$x getName]]} { $x setDoNotTouch 1 } }
repair_design
detailed_placement
clock_tree_synthesis -root_buf sg13cmos5l_buf_16 -buf_list {sg13cmos5l_buf_8 sg13cmos5l_buf_4} -sink_clustering_enable -sink_clustering_size 25 -sink_clustering_max_diameter 60
set_propagated_clock [all_clocks]; detailed_placement; estimate_parasitics -placement
repair_timing -hold -slack_margin 0.1; repair_timing -setup
detailed_placement; check_placement -verbose
set_routing_layers -signal Metal2-Metal4 -clock Metal2-Metal4; set_global_routing_layer_adjustment TopMetal1 1.0
global_route -guide_file $O/route.guide -congestion_iterations 60 -allow_congestion
estimate_parasitics -global_routing
puts "=== AREA"; report_design_area
write_db $O/pre.odb; set_thread_count 2
detailed_route -output_drc $O/drc.rpt -output_maze $O/maze.log -verbose 0 -droute_end_iter 40
filler_placement {sg13cmos5l_decap_8 sg13cmos5l_decap_4 sg13cmos5l_fill_2 sg13cmos5l_fill_1}
write_db $O/final.odb; write_def $O/herald.def; write_verilog $O/herald.nl.v; foreach c {fast typ slow} {write_sdf -corner $c $O/herald_$c.sdf}
source pnr/report.tcl

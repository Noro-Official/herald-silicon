crashbackups stop
gds read $::env(RING_GDS)
load herald_ring
select top cell
drc euclidean on
drc style drc(full)
drc check
drc catchup
foreach {why boxes} [drc listall why] { puts "DRC [llength $boxes] $why :: [lrange $boxes 0 3]" }
quit -noprompt

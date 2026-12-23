crashbackups stop
gds read $::env(RING_GDS)
load herald_ring
select top cell
flatten herald_flat
load herald_flat
extract all
ext2spice lvs
ext2spice -o lvs.spice
quit -noprompt

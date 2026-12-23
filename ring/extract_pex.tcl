crashbackups stop
gds read $::env(RING_GDS)
load herald_ring
select top cell
flatten herald_flat
load herald_flat
extract all
ext2spice lvs
ext2spice cthresh 0.01
ext2spice -o ring_pex.spice
quit -noprompt

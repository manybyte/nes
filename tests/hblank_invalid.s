.include "nes/hblank.inc"
.segment "CODE"
raster_begin _bad, 32, RASTER_MARKER_X, SYS_NTSC
    raster_mask 32, $1e
    raster_scroll 33, 0, 0
raster_end

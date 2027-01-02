.include "nes/hblank.inc"
.segment "CODE"
raster_begin _effects, 32, RASTER_MARKER_X, NES_REGION
    raster_mask 32, $3e
    raster_mask 35, $5e
    raster_mask 38, $1e
    raster_scroll 64, 10, 0
    .ifdef RASTER_TEST_MMC3
        raster_ctrl 96, $88
    .elseif .defined(RASTER_TEST_MMC5)
        raster_ctrl 96, $A0
    .else
        raster_ctrl 96, $80
    .endif
    raster_mask 112, $5e
    .ifdef RASTER_TEST_M30
        raster_chr_m30 160, 1
    .elseif .defined(RASTER_TEST_MMC3)
        raster_chr_mmc3 160, 0, 2
    .elseif .defined(RASTER_TEST_MMC5)
        raster_chr_mmc5_bg 160, 0, 4
    .endif
    .import _scroll_values
    raster_scroll_data 200, _scroll_values
    raster_mask 223, $1e
raster_end
.ifndef RASTER_TEST_RAM
.segment "CHARS"
.repeat 512
    .repeat 8
        .byte $FF
    .endrepeat
    .repeat 8
        .byte 0
    .endrepeat
.endrepeat
.endif

NES_LIBRARY = 1
.include "nes/ppu.inc"
.importzp nmi__frames
.export raster__sync, raster__delay

.segment "RASTER_TIMED"
.proc raster__delay
repeat:
    dex
    bne repeat
    dey
    bne repeat
    rts
.assert >repeat = >(*-1), lderror, "raster delay crosses a page"
.endproc

; Preserve the frame sample in A. Shared timeout covers the prior marker
; clearing and the new hit. The unrolled hit poll has at most 12 cycles
; between status samples, including the block boundary.
.proc raster__sync
    lda nmi__frames
    ldx #0
    ldy #16
clear:
    bit PPU_STATUS
    bvc cleared
    dex
    bne clear
    dey
    bne clear
    clc
    rts
cleared:
    cmp nmi__frames
    bne failed
    ldx #0
poll:
    .repeat 21
        bit PPU_STATUS
        bvs hit
    .endrepeat
    dex
    bne poll
failed:
    clc
    rts
hit:
    cmp nmi__frames
    bne failed
    sec
    rts
.endproc

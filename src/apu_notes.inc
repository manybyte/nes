.include "nes/apu.inc"

SILENT_HI = $07
SILENT_LO = $FF
NTSC_FIRST     = 12
NTSC_HIGH_END  = 48
PAL_FIRST      = 11
PAL_HIGH_END   = 47
DENDY_FIRST    = 12
DENDY_HIGH_END = 48
TIMING_NTSC  = 0
TIMING_PAL   = 1
TIMING_MULTI = 2
TIMING_DENDY = 3

.macro note_period name, first, high_end, lo, hi
.proc name
    tay
    cpy #first
    bcc silent
    ldx #0
    cpy #high_end
    bcs low
    ldx hi - first,y
low:
    lda lo - first,y
    rts
silent:
    ldx #SILENT_HI
    lda #SILENT_LO
    rts
.endproc
.endmacro

.macro region_file pull, region, timing
.export pull, NES_REGION
NES_REGION = region
.segment "HEADER_REGION"
pull:
    .byte timing
.endmacro

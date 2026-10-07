NES_LIBRARY = 1
.include "apu_notes.inc"
.import notes__ntsc_lo, notes__ntsc_hi, notes__pal_lo, notes__pal_hi, notes__dendy_lo, notes__dendy_hi
.import sys__region
.export notes__period

.segment "CODE"
.proc notes__period
    ldx sys__region
    beq ntsc
    dex
    beq pal
    note_period dendy, DENDY_FIRST, DENDY_HIGH_END, notes__dendy_lo, notes__dendy_hi
    note_period ntsc, NTSC_FIRST, NTSC_HIGH_END, notes__ntsc_lo, notes__ntsc_hi
    note_period pal, PAL_FIRST, PAL_HIGH_END, notes__pal_lo, notes__pal_hi
.endproc

region_file _sys__region_all, SYS_ALL, TIMING_MULTI

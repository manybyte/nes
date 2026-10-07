NES_LIBRARY = 1
.include "apu_notes.inc"
.import notes__pal_lo, notes__pal_hi

.export notes__period

.segment "CODE"
note_period notes__period, PAL_FIRST, PAL_HIGH_END, notes__pal_lo, notes__pal_hi

region_file _sys__region_pal, SYS_PAL, TIMING_PAL

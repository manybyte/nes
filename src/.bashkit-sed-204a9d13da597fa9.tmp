NES_LIBRARY = 1
.include "apu_notes.inc"
.import notes__ntsc_lo, notes__ntsc_hi

.export notes__period

.segment "CODE"
note_period notes__period, NTSC_FIRST, NTSC_HIGH_END, notes__ntsc_lo, notes__ntsc_hi

region_file _sys__region_ntsc, SYS_NTSC, TIMING_NTSC

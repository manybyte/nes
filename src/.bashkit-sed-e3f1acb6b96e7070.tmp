NES_LIBRARY = 1
.include "apu_notes.inc"
.import notes__dendy_lo, notes__dendy_hi

.export notes__period

.segment "CODE"
note_period notes__period, DENDY_FIRST, DENDY_HIGH_END, notes__dendy_lo, notes__dendy_hi

region_file _sys__region_dendy, SYS_DENDY, TIMING_DENDY

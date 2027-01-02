.include "chr_native.inc"
.export _chr_map_8k := chr__map_8k, chr__map_8k
.segment "CODE"
chr__map_8k:
    chr_range_byte CHR_CAPACITY_KIB / 8, invalid
    jsr _bank_chr
    chr_ok
invalid:
    chr_bad

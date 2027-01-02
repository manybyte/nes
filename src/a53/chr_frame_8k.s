.include "../chr_native.inc"
.import a53__set_chr_split
.export chr__frame_native := a53__set_chr_split
.export _chr_frame_8k := chr__frame_8k, chr__frame_8k
.segment "CODE"
chr__frame_8k:
    chr_range_byte CHR_CAPACITY_KIB / 8, invalid
    jsr a53__set_chr_split
    chr_ok
invalid:
    chr_bad

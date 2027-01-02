.include "../chr_native.inc"
.import m30__set_chr_split
.export chr__frame_native := m30__set_chr_split
.export _chr_frame_8k := chr__frame_8k, chr__frame_8k
.segment "CODE"
chr__frame_8k:
    chr_range_byte CHR_CAPACITY_KIB / 8, invalid
    jsr m30__set_chr_split
    chr_ok
invalid:
    chr_bad

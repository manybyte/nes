.include "mmc3.inc"
.include "../chr_native.inc"
.segment "CODE"
chr_slot_entry _chr_map_2k, chr__map_2k
    chr_range_byte CHR_CAPACITY_KIB / 2, invalid
    cpy #4
    bcs invalid
.export chr__map_2k_known
chr__map_2k_known:
    asl a
    pha
    tya
    bit mmc3__invert
    bpl normal
    eor #2
normal:
    cmp #2
    bcs pair
    tax
    pla
    jsr mmc3__set_chr
    chr_ok
pair:
    asl a
    sec
    sbc #2
    tax
    pla
    jsr mmc3__set_chr
    inx
    clc
    adc #1
    jsr mmc3__set_chr
    chr_ok
invalid:
    chr_bad

.include "mmc3.inc"
.include "../chr_native.inc"
.segment "CODE"
chr_slot_entry _chr_map_1k, chr__map_1k
    chr_range CHR_CAPACITY_KIB, invalid
    cpy #8
    bcs invalid
.export chr__map_1k_known
chr__map_1k_known:
    pha
    tya
    bit mmc3__invert
    bpl normal
    eor #4
normal:
    cmp #4
    bcc bad_half
    sec
    sbc #2
    tax
    pla
    jsr mmc3__set_chr
    chr_ok
bad_half:
    pla
invalid:
    chr_bad

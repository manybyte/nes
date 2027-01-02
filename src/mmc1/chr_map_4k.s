.include "../chr_native.inc"
.importzp mmc1__ctrl
.import _mmc1_chr0, _mmc1_chr1

.segment "CODE"
chr_slot_entry _chr_map_4k, chr__map_4k
    chr_range_byte CHR_CAPACITY_KIB / 4, invalid
    cpy #2
    bcs invalid
.export chr__map_4k_known
chr__map_4k_known:
    pha
    lda mmc1__ctrl
    and #$10
    beq mode_invalid
    pla
    cpy #0
    bne high
    jsr _mmc1_chr0
    chr_ok
high:
    jsr _mmc1_chr1
    chr_ok
mode_invalid:
    pla
invalid:
    chr_bad

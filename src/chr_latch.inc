.include "chr_native.inc"

.macro chr_map_pair shadow, lowfd, lowfe, highfd, highfe
.segment "CODE"
chr_slot_entry _chr_map_4k, chr__map_4k
    chr_range_byte CHR_CAPACITY_KIB / 4, invalid
    cpy #2
    bcs invalid
    .export chr__map_4k_known
chr__map_4k_known:
    cpy #0
    bne high
    sta lowfd
    sta lowfe
    jmp mark
high:
    sta highfd
    sta highfe
mark:
    lda #CHR_BANK_UNKNOWN
    sta shadow
    chr_ok
invalid:
    chr_bad
.endmacro

.macro chr_map_latch shadow, lowfd, lowfe, highfd, highfe
.segment "CODE"
chr_slot_entry _chr_map_4k_latch, chr__map_4k_latch
    chr_range_byte CHR_CAPACITY_KIB / 4, invalid
    cpy #4
    bcs invalid
    .export chr__map_4k_latch_known
chr__map_4k_latch_known:
    cpy #2
    bcs high
    cpy #1
    beq low_fe
    sta lowfd
    jmp mark
low_fe:
    sta lowfe
    jmp mark
high:
    cpy #3
    beq high_fe
    sta highfd
    jmp mark
high_fe:
    sta highfe
mark:
    lda #CHR_BANK_UNKNOWN
    sta shadow
    chr_ok
invalid:
    chr_bad
.endmacro

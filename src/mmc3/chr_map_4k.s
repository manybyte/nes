.include "mmc3.inc"
.include "../chr_native.inc"
.segment "CODE"
chr_slot_entry _chr_map_4k, chr__map_4k
    chr_range_byte CHR_CAPACITY_KIB / 4, invalid
    cpy #2
    bcs invalid
.export chr__map_4k_known
chr__map_4k_known:
    asl a
    asl a
    pha
    tya
    bit mmc3__invert
    bpl normal
    eor #1
normal:
    cmp #0
    bne singles
    ldx #0
    pla
    jsr mmc3__set_chr
    inx
    clc
    adc #2
    jsr mmc3__set_chr
    chr_ok
singles:
    ldx #2
    pla
next:
    jsr mmc3__set_chr
    inx
    cpx #6
    beq done
    clc
    adc #1
    jmp next
done:
    chr_ok
invalid:
    chr_bad

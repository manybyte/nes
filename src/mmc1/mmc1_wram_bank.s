.importzp mmc1__wram
.import mmc1__put_chr0, mmc1__put_chr1, NES_WRAM_SHIFT
.export _mmc1_wram_bank

WRAM_16K_SHIFT = 8
WRAM_BANK_BITS = $0C

.segment "CODE"
_mmc1_wram_bank:
    asl a
    asl a
    ldx #<(NES_WRAM_SHIFT = WRAM_16K_SHIFT)
    beq shifted
    asl a
shifted:
    eor mmc1__wram
    and #WRAM_BANK_BITS
    eor mmc1__wram
    sta mmc1__wram
    jsr mmc1__put_chr0
    jmp mmc1__put_chr1

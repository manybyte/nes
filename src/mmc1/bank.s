NES_LIBRARY = 1
.include "nes/bank.inc"
.import NES_CHR_BANKS, NES_PRG_BANKS
.exportzp mmc1__ctrl, mmc1__chr0, mmc1__chr1, mmc1__wram, mmc1__seq
.export bank__init, mmc1__put_ctrl, mmc1__put_chr0, mmc1__put_chr1, mmc1__put_prg

MMC1_CONTROL = $8000
MMC1_CHR0    = $A000
MMC1_CHR1    = $C000
MMC1_PRG     = $E000
MMC1_RESET   = $80
.include "control.inc"
WRAM_OFF     = $10
BOARD_BITS   = $1E
HALF         = $10

.segment "ZEROPAGE"
bank__reg:
    .res 1
_bank_shadow = bank__reg
mmc1__ctrl:
    .res 1
mmc1__chr0:
    .res 1
mmc1__chr1:
    .res 1
mmc1__wram:
    .res 1
mmc1__seq:
    .res 1

.macro serial preg
    sta preg
    lsr a
    sta preg
    lsr a
    sta preg
    lsr a
    sta preg
    lsr a
    sta preg
.endmacro

.macro put plabel, preg, pvalue
plabel:
    ldx mmc1__seq
    lda #MMC1_RESET
    sta preg
    pvalue
    serial preg
    cpx mmc1__seq
    bne plabel
    inc mmc1__seq
    rts
.endmacro

.macro ctrl_value
    lda mmc1__ctrl
.endmacro

.macro prg_value
    lda bank__reg
    eor mmc1__wram
    and #WRAM_OFF
    eor bank__reg
.endmacro

.macro chr_value pchr
    lda bank__reg
    eor mmc1__wram
    and #<((NES_PRG_BANKS > 16) * HALF)
    eor mmc1__wram
    eor pchr
    and #<((NES_CHR_BANKS = 0) * BOARD_BITS)
    eor pchr
.endmacro

.macro chr0_value
    chr_value mmc1__chr0
.endmacro

.macro chr1_value
    chr_value mmc1__chr1
.endmacro

.segment "CODE"
    put mmc1__put_ctrl, MMC1_CONTROL, ctrl_value

    put mmc1__put_chr0, MMC1_CHR0, chr0_value

    put mmc1__put_chr1, MMC1_CHR1, chr1_value

    put mmc1__put_prg, MMC1_PRG, prg_value

.segment "STARTUP_MAP"
bank__init:
    lda #<MMC1_DEFAULT
    sta mmc1__ctrl
    lda #WRAM_OFF
    sta mmc1__wram
    lda #0
    sta bank__reg
    sta mmc1__chr0
    lda #1
    sta mmc1__chr1
    jsr mmc1__put_ctrl
    jsr mmc1__put_chr0
    jsr mmc1__put_chr1
    jsr mmc1__put_prg

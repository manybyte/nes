.include "nes/mapper_mmc3.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail
.export _main

STAGE = $6000
SAVE  = $6001
MAGIC = $A7
SAVED = $C3
RESET_VECTOR = $FFFC

.segment "CODE"
_main:
    lda #0
    sta SAVE
    lda #MMC3_WRAM_READONLY
    jsr _mmc3_wram
    lda STAGE
    cmp #MAGIC
    beq after_reset
    lda #MMC3_WRAM_ON
    jsr _mmc3_wram
    lda #MAGIC
    sta STAGE
    lda #SAVED
    sta SAVE
    lda #MMC3_WRAM_OFF
    jsr _mmc3_wram
    lda #0
    sta SAVE
    jmp (RESET_VECTOR)

after_reset:
    lda SAVE
    pha
    lda #MMC3_WRAM_ON
    jsr _mmc3_wram
    lda #0
    sta STAGE
    lda #MMC3_WRAM_OFF
    jsr _mmc3_wram
    pla
    cmp #SAVED
    beq kept
    lda #1
    jmp _test_fail
kept:
    jmp _test_pass

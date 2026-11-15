.include "a53.inc"
.export bank__init, a53__put

.segment "ZEROPAGE"
bank__reg:
    .res 1        ; the register select last written to $5000
bank__prg:
    .res 1        ; the inner PRG bank, bits 0-3

.segment "BSS"
a53__chr:
    .res 1        ; the CHR bank, bits 0-1
a53__mirror:
    .res 1        ; the mirroring mode bits 0-1; bit 0 is the one-screen page
a53__page:
    .res 1        ; the page bit sent with the last $00/$01 write, for the retry

.segment "CODE"
; a53__put: X = register number, A = value: shadow, select, then data
a53__put:
    stx bank__reg
    stx $5000
    sta $8000
    rts

.segment "STARTUP_MAP"
bank__init:
    ldx #REG_OUTER
    lda #$FF
    jsr a53__put               ; $81: outer bank, so the fixed $C000 bank is the last one
    lda #HEADER_MIRROR         ; start-up mirroring from the cfg's header
    cmp #2                     ; one-screen / four-screen declared: start on the lower page
    bcs start_low              ; one-screen / four-screen declared: start on the lower page
    eor #2                     ; BANK_MIRROR_* -> mode bits
    jmp store
start_low:
    lda #MODE_LOW
store:
    sta a53__mirror
    ora #MODE_BASE
    ldx #REG_MODE
    jsr a53__put               ; $80: PRG mode 3, 256 KB, the header mirroring
    lda a53__mirror
    and #1
    asl a
    asl a
    asl a
    asl a
    ldx #REG_PRG
    jsr a53__put               ; $01: bank 0, page in bit 4
    ldx #REG_CHR
    jsr a53__put               ; $00: CHR bank 0, page in bit 4; falls into STARTUP_LIB

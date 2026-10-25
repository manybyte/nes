.ifndef NES_LIBRARY
NES_LIBRARY = 1
.endif
.include "nes/bank.inc"
.include "nes/mapper_mmc3.inc"
.include "../mirror.inc"

.globalzp bank__prg, bank__data
.global mmc3__put, mmc3__chr, mmc3__layout, mmc3__invert, mmc3__mirror, bank__misuse

REG_SELECT  = $8000
REG_DATA    = $8001
REG_MIRROR  = $A000
REG_WRAM    = $A001
REG_LATCH   = $C000
REG_RELOAD  = $C001
REG_DISABLE = $E000
REG_ENABLE  = $E001

PRG_REGISTER  = 6
DATA_REGISTER = 7
INVERT        = $80

.macro acknowledge
    sta REG_DISABLE
    sta REG_ENABLE
.endmacro

.macro bank_switch pshadow, pwindow, pregister
    tsx
    pha
    lda $0102,x
    and #$E0
    cmp #>pwindow
    bne :+
    jmp bank__misuse
:
    pla
    sta pshadow
    ldx #pregister
    jmp mmc3__put
.endmacro

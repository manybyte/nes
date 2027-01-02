.ifndef NES_LIBRARY
NES_LIBRARY = 1
.endif
.include "nes/chr.inc"

; C fastcall has the 16-bit bank in A/X and the slot on the C stack.
; Assembly callers enter directly with the slot in Y.
.macro chr_slot_entry cfn, native
    .export cfn, native
    .import popa
    cfn:
        pha
        jsr popa              ; cc65 popa preserves X
        tay
        pla
    native:
.endmacro

.macro chr_range limit, bad
    .local @valid
    cpx #>(limit)
    bcc @valid
    bne bad
    cmp #<(limit)
    bcs bad
@valid:
.endmacro

.macro chr_range_byte limit, bad
    cpx #0
    bne bad
    cmp #<(limit)
    bcs bad
.endmacro

.macro chr_ok
    lda #1
    ldx #0
    rts
.endmacro

.macro chr_bad
    lda #0
    tax
    rts
.endmacro

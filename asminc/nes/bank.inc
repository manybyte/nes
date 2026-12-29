.ifndef NES_BANK_INC
NES_BANK_INC = 1

.include "nes/sys.inc"

BANK_MIRROR_V    = 0
BANK_MIRROR_H    = 1
BANK_MIRROR_LOW  = 2
BANK_MIRROR_HIGH = 3
BANK_MIRROR_FOUR = 4
BANK_STACK_DEPTH = 8

.global _bank_prg
.global _bank_prg_get
.global _bank_data
.global _bank_data_get
; Mainline data scopes only. Guard push and matching pop with _bank_can_push.
.global _bank_can_push
.global _bank_push
.global _bank_pop
.global _bank_chr
.global _bank_chr_get
.global _bank_mirror
.global _bank_mirror_get
.global _bank_call
.global _bank_far
.global bank__farjmp
.globalzp bank__reg
.globalzp _bank_shadow
.importzp ptr4, tmp4

.macro bank__far pbank, plabel
    pha
    lda #<(plabel)
    sta ptr4
    lda #>(plabel)
    sta ptr4+1
    lda #<(pbank)
    sta tmp4
    pla
.endmacro

.macro farjsr pbank, plabel
    bank__far pbank, plabel
    jsr _bank_far
.endmacro

.macro farjmp pbank, plabel
    bank__far pbank, plabel
    jmp bank__farjmp
.endmacro

.macro bank_prg_fixed pbank
    lda #pbank
    jsr _bank_prg               ; mapper protocol and clobbers of _bank_prg
.endmacro

.endif

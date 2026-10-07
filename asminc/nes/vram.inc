.ifndef NES_VRAM_INC
NES_VRAM_INC = 1

.include "nes/sys.inc"

.global _vram_addr
.global _vram_put
.global _vram_fill
.global _vram_write
.global _vram_read
.global _vram_inc
.global _vram_unrle

.if .not .definedmacro(nes__ldax)
.macro nes__ldax arg
    .if (.match (.left (1, {arg}), #))
        lda #<(.right (.tcount ({arg})-1, {arg}))
        ldx #>(.right (.tcount ({arg})-1, {arg}))
    .else
        lda arg
        ldx 1+(arg)
    .endif
.endmacro
.endif

.macro vram_fill pvalue, plen
    .import pusha
    lda pvalue
    jsr pusha
    nes__ldax plen
    jsr _vram_fill
.endmacro

.macro vram_write psrc, plen
    .import pushax
    nes__ldax psrc
    jsr pushax
    nes__ldax plen
    jsr _vram_write
.endmacro

.macro vram_read pdst, plen
    .import pushax
    nes__ldax pdst
    jsr pushax
    nes__ldax plen
    jsr _vram_read
.endmacro

.endif

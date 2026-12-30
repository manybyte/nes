.ifndef NES_VRAM_INC
NES_VRAM_INC = 1

.include "nes/sys.inc"

.global _vram_addr
.global _vram_put
.global _vram_fill
.global _vram_write
; Rendering off, exclusive PPU access, select +1/+32 and address first.
; Zero length does nothing. read primes once for pattern/nametable reads.
; read_raw reads exactly len bytes (palette readback, mask with $3F).
.global _vram_read_raw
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

.macro vram_read_raw pdst, plen
    .import pushax
    nes__ldax pdst
    jsr pushax
    nes__ldax plen
    jsr _vram_read_raw
.endmacro

.macro vram_read pdst, plen
    .import pushax
    nes__ldax pdst
    jsr pushax
    nes__ldax plen
    jsr _vram_read
.endmacro

; Pointer and input size on C stack, output limit in A/X.
; Returns false without touching the PPU on malformed or oversized input.
.global _vram_unrle_checked

.endif

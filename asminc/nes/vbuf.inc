.ifndef NES_VBUF_INC
NES_VBUF_INC = 1

.include "nes/sys.inc"

VBUF_SIZE = 128

.global _vbuf_put
.global _vbuf_write
.global _vbuf_write_v
.global _vbuf_fill
.global _vbuf_free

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

.macro vbuf_put paddr, pvalue
    .import pushax
    nes__ldax paddr
    jsr pushax
    lda pvalue
    jsr _vbuf_put
.endmacro

.macro vbuf_write paddr, psrc, plen
    .import pushax
    nes__ldax paddr
    jsr pushax
    nes__ldax psrc
    jsr pushax
    lda plen
    jsr _vbuf_write
.endmacro

.macro vbuf_write_v paddr, psrc, plen
    .import pushax
    nes__ldax paddr
    jsr pushax
    nes__ldax psrc
    jsr pushax
    lda plen
    jsr _vbuf_write_v
.endmacro

.macro vbuf_fill paddr, pvalue, plen
    .import pushax, pusha
    nes__ldax paddr
    jsr pushax
    lda pvalue
    jsr pusha
    lda plen
    jsr _vbuf_fill
.endmacro

VBUF_HEAD = 5
.global _vbuf_fill_v
; Mainline only, checked calls return 0 on empty or insufficient space.
.global _vbuf_try_put, _vbuf_try_write, _vbuf_try_write_v
.global _vbuf_try_fill, _vbuf_try_fill_v
.struct vbuf_stream
    addr      .word
    src       .word
    remaining .word
    vertical  .byte
.endstruct
; Stream pointer on C stack, budget in A, bytes queued in A.
.global _vbuf_stream_step

.macro vbuf_fill_v paddr, pvalue, plen
    .import pushax, pusha
    nes__ldax paddr
    jsr pushax
    lda pvalue
    jsr pusha
    lda plen
    jsr _vbuf_fill_v
.endmacro

.endif

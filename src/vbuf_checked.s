NES_LIBRARY = 1
.include "nes/vbuf.inc"
.importzp vbuf__len

; The queue has one producer and only flushes after nmi_wait. Compare
; lengths across the original call to share its exact capacity checks.
.macro checked name, writer
.proc name
    tay
    lda vbuf__len
    pha
    tya
    jsr writer
    pla
    cmp vbuf__len
    lda #0
    ldx #0
    bcs :+
    lda #1
:
    rts
.endproc
.endmacro

.segment "CODE"
checked _vbuf_try_put, _vbuf_put
checked _vbuf_try_write, _vbuf_write
checked _vbuf_try_write_v, _vbuf_write_v
checked _vbuf_try_fill, _vbuf_fill
checked _vbuf_try_fill_v, _vbuf_fill_v

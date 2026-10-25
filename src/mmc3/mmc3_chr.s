.include "mmc3.inc"
.forceimport bank__restore
.import popa

.segment "CODE"
_mmc3_chr:
    pha
    jsr popa
    tax
    pla
mmc3__set_chr:
    sta mmc3__chr,x
    jmp mmc3__put

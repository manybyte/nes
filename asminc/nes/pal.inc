.ifndef NES_PAL_INC
NES_PAL_INC = 1

.include "nes/sys.inc"

.global _pal_all
.global _pal_bg
.global _pal_spr
.global _pal_col
.global _pal_clear
.global _pal_bright

.macro pal_col pindex, pcolor
    .import pusha
    lda pindex
    jsr pusha
    lda pcolor
    jsr _pal_col
.endmacro

.endif

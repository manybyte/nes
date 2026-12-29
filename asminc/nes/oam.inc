.ifndef NES_OAM_INC
NES_OAM_INC = 1

.include "nes/sys.inc"

OAM_BUF    = $0200
OAM_FLIP_H = $40
OAM_FLIP_V = $80
OAM_BEHIND = $20

; Full after 64 entries until clear/set. get returns the wrapped byte offset.
.global _oam_full
.global _oam_clear
.global _oam_spr
.global _oam_meta_spr
.global _oam_spr_fast
.globalzp _oam_spr_x, _oam_spr_y, _oam_spr_tile
.global _oam_hide_rest
.global _oam_get
.global _oam_set
.global _oam_size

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

.macro oam_spr px, py, ptile, pattr
    .import pusha
    lda px
    jsr pusha
    lda py
    jsr pusha
    lda ptile
    jsr pusha
    lda pattr
    jsr _oam_spr
.endmacro

.macro oam_meta_spr px, py, pdata
    .import pusha
    lda px
    jsr pusha
    lda py
    jsr pusha
    nes__ldax pdata
    jsr _oam_meta_spr
.endmacro

.endif

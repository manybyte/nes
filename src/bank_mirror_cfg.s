.include "mirror.inc"
.export bank__mirror_cfg

.segment "CODE"
bank__mirror_cfg:
    lda #<HEADER_MIRROR
    ldx #0
    rts

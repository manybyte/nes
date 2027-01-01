.include "nes/oam.inc"
.export _asm_clip_test, _long_clip, _capacity_clip

.segment "RODATA"
_long_clip:
.repeat 70
    .byte $81,0,2,0
.endrepeat
    .byte 0,$80,2,0  ; signed Y -128 is allowed
    .byte 1,0,2,$40
    .byte $80
_capacity_clip:
.repeat 66
    .byte 0,0,2,$80
.endrepeat
    .byte $80
asm_frame:
    .byte 0,0,2,0
    .byte 8,8,4,$40
    .byte $80

.segment "CODE"
.proc _asm_clip_test
    lda #<asm_frame
    sta oam_clip_data
    lda #>asm_frame
    sta oam_clip_data+1
    lda #<(-8)
    sta oam_clip_x
    lda #>(-8)
    sta oam_clip_x+1
    lda #<(-7)
    sta oam_clip_y
    lda #>(-7)
    sta oam_clip_y+1
    jmp oam_meta_clip_asm
.endproc

; Tile zero is transparent; tiles 2 and 3 form an opaque 8x16 sprite.
.segment "CHARS"
.res 32, 0
.repeat 2
    .res 8, $FF
    .res 8, 0
.endrepeat

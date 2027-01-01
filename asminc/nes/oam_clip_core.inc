.ifndef NES_OAM_CLIP_CORE_INC
NES_OAM_CLIP_CORE_INC = 1

; Shared mainline renderer. The full-view specialization omits comparisons
; implied by the PPU's origin encoding. Bounds contain inclusive OAM limits
; in X min/max, Y min/max order. The writable pointer and signed physical
; screen origin words and bounded limits are writable scratch after the call.
; reserved=1 is for hosts with a nonzero initial cursor, where cursor=0
; already identifies exhausted capacity and no separate full byte is needed.
.macro nes_oam_clip_core proc_name, sprite_buffer, cursor, full, data, xpos, ypos, bounds, physical, reserved
.proc proc_name
    .if reserved
    lda cursor
    bne ready
    .else
    lda full
    beq ready
    .endif
return:
    rts
ready:
    ; (delta XOR $80) + (origin-$80) is signed addition without
    ; sign extension. Y uses -$81 to convert physical Y to OAM Y.
    ; A biased high byte other than $00/$FF cannot yield a valid origin.
    sec
    lda xpos
    sbc #$80
    sta xpos
    lda xpos+1
    sbc #0
    sta xpos+1
    beq :+
    cmp #$FF
    bne return
:
    sec
    lda ypos
    sbc #$81
    sta ypos
    lda ypos+1
    sbc #0
    sta ypos+1
    beq :+
    cmp #$FF
    bne return
:
    .if !physical
    lda bounds+3
    cmp #239
    bcc :+
    lda #238
    sta bounds+3
:
    .endif
    ldx cursor
    ldy #0
next:
    lda (data),y
    cmp #$80
    beq finish
    eor #$80
    clc
    adc xpos
    ; The resulting high byte is zero precisely when carry is clear
    ; for a $00 biased high byte, or set for a $FF biased high byte.
    bit xpos+1
    bpl x_nonnegative
    bcc skip_x
    bcs x_valid
x_nonnegative:
    bcs skip_x
x_valid:
    .if !physical
    cmp bounds
    bcc skip_x
    cmp bounds+1
    beq :+
    bcs skip_x
:
    .endif
    pha
    iny
    lda (data),y
    eor #$80
    clc
    adc ypos
    bit ypos+1
    bpl y_nonnegative
    bcc skip_y
    bcs y_valid
y_nonnegative:
    bcs skip_y
y_valid:
    .if physical
    cmp #239
    bcs skip_y
    .else
    cmp bounds+2
    bcc skip_y
    cmp bounds+3
    beq :+
    bcs skip_y
:
    .endif
    sta sprite_buffer,x
    pla
    sta sprite_buffer+3,x
    iny
    lda (data),y
    sta sprite_buffer+1,x
    iny
    lda (data),y
    sta sprite_buffer+2,x
    inx
    inx
    inx
    inx
    beq filled
advance:
    iny
    bne next
    inc data+1
    jmp next
filled:
    .if !reserved
    inc full
    .endif
finish:
    stx cursor
    rts
skip_y:
    pla
    jmp skip_tail
skip_x:
    iny
skip_tail:
    iny
    iny
    bne advance ; current record ends on index 3 modulo 4
.endproc
.endmacro

.endif

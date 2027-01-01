.ifndef NES_OAM_META_CORE_INC
NES_OAM_META_CORE_INC = 1
; Existing modulo-256 record append loop. Y starts at zero and is scratch.
; Perform caller's full check before entering. reserved=1 is for hosts
; whose cursor starts above zero and can itself identify full on wrap.
.macro nes_oam_meta_records sprite_buffer, cursor, full, data, xpos, ypos, reserved
    .local loop, done
    ldx cursor
    lda (data),y
    cmp #$80
    beq done
loop:
    clc
    adc xpos
    sta sprite_buffer+3,x
    iny
    lda (data),y
    clc
    adc ypos
    sta sprite_buffer+0,x
    iny
    lda (data),y
    sta sprite_buffer+1,x
    iny
    lda (data),y
    sta sprite_buffer+2,x
    iny
    inx
    inx
    inx
    inx
    bne :+
    .if reserved
    jmp done
    .else
    inc full               ; stop before Y can wrap back to the first entry
    bne done
    .endif
:
    lda (data),y
    cmp #$80
    bne loop
done:
    stx cursor
.endmacro
.endif

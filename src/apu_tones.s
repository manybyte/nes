NES_LIBRARY = 1
.include "nes/apu.inc"
.importzp c_sp, tmp1, tmp2
.import incsp3, apu__enable, apu__status, apu__pulse_hi, incsp4, incsp1, incsp2

.segment "CODE"
.proc _apu_pulse_hold
    ARG_LO = 0
    ARG_HI = 1
    ARG_CH = 2
    HI_WRITTEN = $80

    ora #(APU_PULSE_CTRL_LOOP | APU_PULSE_CTRL_CONST)
    sta tmp1
    ldy #ARG_CH
    lda (c_sp),y
    sta tmp2
    tax
    inx
    txa
    ora apu__enable
    jsr apu__status
    lda tmp2
    asl
    asl
    tax
    lda tmp1
    sta APU_PULSE1_CTRL,x
    ldy #ARG_LO
    lda (c_sp),y
    sta APU_PULSE1_LO,x
    ldy #ARG_HI
    lda (c_sp),y
    and #$07
    ora #HI_WRITTEN
    ldy tmp2
    cmp apu__pulse_hi,y
    beq same
    sta apu__pulse_hi,y
    and #$07
    sta APU_PULSE1_HI,x
same:
    jmp incsp3
.endproc

.proc _apu_pulse_fade
    ARG_DECAY = 0
    ARG_LO    = 1
    ARG_HI    = 2
    ARG_CH    = 3

    asl
    asl
    asl
    sta tmp1
    ldy #ARG_CH
    lda (c_sp),y
    sta tmp2
    tax
    inx
    txa
    ora apu__enable
    jsr apu__status
    lda tmp2
    asl
    asl
    tax
    ldy #ARG_DECAY
    lda (c_sp),y
    sta APU_PULSE1_CTRL,x
    ldy #ARG_LO
    lda (c_sp),y
    sta APU_PULSE1_LO,x
    ldy #ARG_HI
    lda (c_sp),y
    and #$07
    ora tmp1
    sta APU_PULSE1_HI,x
    ldy tmp2
    lda #$00
    sta apu__pulse_hi,y
    jmp incsp4
.endproc

.proc _apu_pulse_volume
    ora #(APU_PULSE_CTRL_LOOP | APU_PULSE_CTRL_CONST)
    pha
    ldy #0
    lda (c_sp),y
    asl
    asl
    tax
    pla
    sta APU_PULSE1_CTRL,x
    jmp incsp1
.endproc

.proc _apu_pulse_pitch
    HI_WRITTEN = $80

    sta tmp1
    txa
    and #$07
    ora #HI_WRITTEN
    sta tmp2
    ldy #0
    lda (c_sp),y
    tay
    asl
    asl
    tax
    lda tmp1
    sta APU_PULSE1_LO,x
    lda tmp2
    cmp apu__pulse_hi,y
    beq same
    sta apu__pulse_hi,y
    and #$07
    sta APU_PULSE1_HI,x
same:
    jmp incsp1
.endproc

.proc _apu_pulse_sweep
    pha
    ldy #0
    lda (c_sp),y
    asl
    asl
    tax
    pla
    sta APU_PULSE1_SWEEP,x
    jmp incsp1
.endproc

.proc _apu_tri_hold
    sta APU_TRI_LO
    txa
    and #$07
    tax
    lda apu__enable
    ora #APU_STATUS_TRI
    jsr apu__status
    lda #(APU_TRI_CTRL_HALT | APU_TRI_CTRL_LINEAR)
    sta APU_TRI_CTRL
    stx APU_TRI_HI
    rts
.endproc

.proc _apu_tri_timed
    ARG_LO = 0
    ARG_HI = 1

    asl
    asl
    asl
    sta tmp1
    lda apu__enable
    ora #APU_STATUS_TRI
    jsr apu__status
    lda #APU_TRI_CTRL_LINEAR
    sta APU_TRI_CTRL
    ldy #ARG_LO
    lda (c_sp),y
    sta APU_TRI_LO
    ldy #ARG_HI
    lda (c_sp),y
    and #$07
    ora tmp1
    sta APU_TRI_HI
    jmp incsp2
.endproc

.proc _apu_noise_hold
    ora #(APU_NOISE_CTRL_LOOP | APU_NOISE_CTRL_CONST)
    sta APU_NOISE_CTRL
    ldy #0
    lda (c_sp),y
    sta APU_NOISE_PERIOD
    lda apu__enable
    ora #APU_STATUS_NOISE
    jsr apu__status
    lda #$00
    sta APU_NOISE_LEN
    jmp incsp1
.endproc

.proc _apu_noise_fade
    ARG_DECAY  = 0
    ARG_PERIOD = 1

    asl
    asl
    asl
    sta tmp1
    lda apu__enable
    ora #APU_STATUS_NOISE
    jsr apu__status
    ldy #ARG_DECAY
    lda (c_sp),y
    sta APU_NOISE_CTRL
    ldy #ARG_PERIOD
    lda (c_sp),y
    sta APU_NOISE_PERIOD
    lda tmp1
    sta APU_NOISE_LEN
    jmp incsp2
.endproc

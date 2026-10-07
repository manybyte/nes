NES_LIBRARY = 1
.include "nes/apu.inc"
.export apu__enable, apu__pulse_hi, apu__status

.segment "BSS"
apu__enable:   .res 1
apu__pulse_hi: .res 2

.segment "CODE"
apu__status:
    sta apu__enable
    lda APU_STATUS
    and #APU_STATUS_DMC
    ora apu__enable
    sta APU_STATUS
    rts

.proc _apu_init
    lda #APU_FRAME_IRQ_OFF
    sta APU_FRAME
    lda #$00
    sta APU_STATUS
    sta APU_DMC_CTRL
    sta apu__pulse_hi
    sta apu__pulse_hi+1
    lda #(APU_PULSE_CTRL_LOOP | APU_PULSE_CTRL_CONST)
    sta APU_PULSE1_CTRL
    sta APU_PULSE2_CTRL
    sta APU_NOISE_CTRL
    lda #APU_PULSE_SWEEP_NEGATE
    sta APU_PULSE1_SWEEP
    sta APU_PULSE2_SWEEP
    lda #APU_TRI_CTRL_HALT
    sta APU_TRI_CTRL
    lda #(APU_STATUS_PULSE1 | APU_STATUS_PULSE2 | APU_STATUS_TRI | APU_STATUS_NOISE)
    sta apu__enable
    sta APU_STATUS
    rts
.endproc

.proc _apu_mute
    lda #$00
    sta apu__enable
    sta apu__pulse_hi
    sta apu__pulse_hi+1
    sta APU_STATUS
    rts
.endproc

.proc _apu_stop
    tax
    cpx #APU_CH_DMC
    bne keep_dmc
    lda apu__enable
    sta APU_STATUS
    rts
keep_dmc:
    lda channel_bit,x
    eor #$FF
    and apu__enable
    jsr apu__status
    cpx #APU_CH_TRI
    bcs done
    lda #$00
    sta apu__pulse_hi,x
done:
    rts

.segment "RODATA"
channel_bit:
    .byte APU_STATUS_PULSE1, APU_STATUS_PULSE2, APU_STATUS_TRI, APU_STATUS_NOISE
.endproc

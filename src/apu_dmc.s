NES_LIBRARY = 1
.include "nes/apu.inc"
.importzp c_sp, tmp1
.import incsp4, apu__enable

.segment "CODE"
.proc _apu_dmc_play
    ARG_LEN_LO    = 0
    ARG_LEN_HI    = 1
    ARG_SAMPLE_LO = 2
    ARG_SAMPLE_HI = 3

    and #<~APU_DMC_CTRL_IRQ
    sta APU_DMC_CTRL
    ldy #ARG_SAMPLE_LO
    lda (c_sp),y
    sta tmp1
    iny
    lda (c_sp),y
    asl tmp1
    rol a
    asl tmp1
    rol a
    sta APU_DMC_ADDR
    ldy #ARG_LEN_LO
    lda (c_sp),y
    sec
    sbc #$01
    sta tmp1
    iny
    lda (c_sp),y
    sbc #$00
    lsr a
    ror tmp1
    lsr a
    ror tmp1
    lsr a
    ror tmp1
    lsr a
    ror tmp1
    lda tmp1
    sta APU_DMC_LEN
    lda apu__enable
    sta APU_STATUS
    ora #APU_STATUS_DMC
    sta APU_STATUS
    jmp incsp4
.endproc

.proc _apu_dmc_level
    and #APU_DMC_LOAD_LEVEL
    sta APU_DMC_LOAD
    rts
.endproc

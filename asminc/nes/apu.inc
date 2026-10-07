.ifndef NES_APU_INC
NES_APU_INC = 1

.include "nes/sys.inc"

APU_PULSE1_CTRL  = $4000
APU_PULSE1_SWEEP = $4001
APU_PULSE1_LO    = $4002
APU_PULSE1_HI    = $4003
APU_PULSE2_CTRL  = $4004
APU_PULSE2_SWEEP = $4005
APU_PULSE2_LO    = $4006
APU_PULSE2_HI    = $4007
APU_TRI_CTRL     = $4008
APU_TRI_LO       = $400A
APU_TRI_HI       = $400B
APU_NOISE_CTRL   = $400C
APU_NOISE_PERIOD = $400E
APU_NOISE_LEN    = $400F
APU_DMC_CTRL     = $4010
APU_DMC_LOAD     = $4011
APU_DMC_ADDR     = $4012
APU_DMC_LEN      = $4013
APU_STATUS       = $4015
APU_FRAME        = $4017

APU_STATUS_PULSE1 = $01
APU_STATUS_PULSE2 = $02
APU_STATUS_TRI    = $04
APU_STATUS_NOISE  = $08
APU_STATUS_DMC    = $10

APU_PULSE_CTRL_DUTY_12 = $00
APU_PULSE_CTRL_DUTY_25 = $40
APU_PULSE_CTRL_DUTY_50 = $80
APU_PULSE_CTRL_DUTY_75 = $C0
APU_PULSE_CTRL_LOOP    = $20
APU_PULSE_CTRL_CONST   = $10
APU_PULSE_CTRL_VOL     = $0F

APU_PULSE_SWEEP_ON     = $80
APU_PULSE_SWEEP_NEGATE = $08
.define APU_PULSE_SWEEP_SET(period, shift, negate) ($80 | (((period) & 7) << 4) | (((negate) & 1) << 3) | ((shift) & 7))

APU_TRI_CTRL_HALT   = $80
APU_TRI_CTRL_LINEAR = $7F

APU_NOISE_CTRL_LOOP    = $20
APU_NOISE_CTRL_CONST   = $10
APU_NOISE_CTRL_VOL     = $0F
APU_NOISE_PERIOD_SHORT = $80

APU_DMC_CTRL_IRQ   = $80
APU_DMC_CTRL_LOOP  = $40
APU_DMC_CTRL_RATE  = $0F
APU_DMC_LOAD_LEVEL = $7F
; DMC rate index -> NTSC sample rate: 0 4182 Hz, 1 4710 Hz, 2 5264 Hz, 3 5593 Hz, 4 6258 Hz, 5 7046 Hz, 6 7919 Hz, 7 8363 Hz, 8 9420 Hz, 9 11186 Hz, 10 12604 Hz, 11 13983 Hz, 12 16885 Hz, 13 21307 Hz, 14 24858 Hz, 15 33144 Hz
APU_DMC_RATE_0  = 0
APU_DMC_RATE_1  = 1
APU_DMC_RATE_2  = 2
APU_DMC_RATE_3  = 3
APU_DMC_RATE_4  = 4
APU_DMC_RATE_5  = 5
APU_DMC_RATE_6  = 6
APU_DMC_RATE_7  = 7
APU_DMC_RATE_8  = 8
APU_DMC_RATE_9  = 9
APU_DMC_RATE_10 = 10
APU_DMC_RATE_11 = 11
APU_DMC_RATE_12 = 12
APU_DMC_RATE_13 = 13
APU_DMC_RATE_14 = 14
APU_DMC_RATE_15 = 15

APU_FRAME_5STEP   = $80
APU_FRAME_IRQ_OFF = $40

APU_CH_PULSE1 = 0
APU_CH_PULSE2 = 1
APU_CH_TRI    = 2
APU_CH_NOISE  = 3
APU_CH_DMC    = 4

.global _apu_init
.global _apu_mute
.global _apu_pulse_hold
.global _apu_pulse_fade
.global _apu_pulse_pitch
.global _apu_pulse_volume
.global _apu_pulse_sweep
.global _apu_tri_hold
.global _apu_tri_timed
.global _apu_noise_hold
.global _apu_noise_fade
.global _apu_dmc_play
.global _apu_dmc_level
.global _apu_stop
.global _apu_note_period

.endif

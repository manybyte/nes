#ifndef NES_APU_H
#define NES_APU_H
#include <nes/sys.h>

#define APU_PULSE1_CTRL  (*(volatile uint8 *)0x4000)
#define APU_PULSE1_SWEEP (*(volatile uint8 *)0x4001)
#define APU_PULSE1_LO    (*(volatile uint8 *)0x4002)
#define APU_PULSE1_HI    (*(volatile uint8 *)0x4003)
#define APU_PULSE2_CTRL  (*(volatile uint8 *)0x4004)
#define APU_PULSE2_SWEEP (*(volatile uint8 *)0x4005)
#define APU_PULSE2_LO    (*(volatile uint8 *)0x4006)
#define APU_PULSE2_HI    (*(volatile uint8 *)0x4007)
#define APU_TRI_CTRL     (*(volatile uint8 *)0x4008)
#define APU_TRI_LO       (*(volatile uint8 *)0x400A)
#define APU_TRI_HI       (*(volatile uint8 *)0x400B)
#define APU_NOISE_CTRL   (*(volatile uint8 *)0x400C)
#define APU_NOISE_PERIOD (*(volatile uint8 *)0x400E)
#define APU_NOISE_LEN    (*(volatile uint8 *)0x400F)
#define APU_DMC_CTRL     (*(volatile uint8 *)0x4010)
#define APU_DMC_LOAD     (*(volatile uint8 *)0x4011)
#define APU_DMC_ADDR     (*(volatile uint8 *)0x4012)
#define APU_DMC_LEN      (*(volatile uint8 *)0x4013)
#define APU_STATUS       (*(volatile uint8 *)0x4015)
#define APU_FRAME        (*(volatile uint8 *)0x4017)

#define APU_STATUS_PULSE1 0x01
#define APU_STATUS_PULSE2 0x02
#define APU_STATUS_TRI    0x04
#define APU_STATUS_NOISE  0x08
#define APU_STATUS_DMC    0x10

#define APU_PULSE_CTRL_DUTY_12 0x00
#define APU_PULSE_CTRL_DUTY_25 0x40
#define APU_PULSE_CTRL_DUTY_50 0x80
#define APU_PULSE_CTRL_DUTY_75 0xC0
#define APU_PULSE_CTRL_LOOP    0x20
#define APU_PULSE_CTRL_CONST   0x10
#define APU_PULSE_CTRL_VOL     0x0F

#define APU_PULSE_SWEEP_ON     0x80
#define APU_PULSE_SWEEP_NEGATE 0x08
#define APU_PULSE_SWEEP_SET(period, shift, negate) (0x80 | (((period) & 7) << 4) | (((negate) & 1) << 3) | ((shift) & 7))

#define APU_TRI_CTRL_HALT   0x80
#define APU_TRI_CTRL_LINEAR 0x7F

#define APU_NOISE_CTRL_LOOP    0x20
#define APU_NOISE_CTRL_CONST   0x10
#define APU_NOISE_CTRL_VOL     0x0F
#define APU_NOISE_PERIOD_SHORT 0x80

#define APU_DMC_CTRL_IRQ   0x80
#define APU_DMC_CTRL_LOOP  0x40
#define APU_DMC_CTRL_RATE  0x0F
#define APU_DMC_LOAD_LEVEL 0x7F
/* DMC rate index -> NTSC sample rate: 0 4182 Hz, 1 4710 Hz, 2 5264 Hz, 3 5593 Hz, 4 6258 Hz, 5 7046 Hz, 6 7919 Hz, 7 8363 Hz, 8 9420 Hz, 9 11186 Hz, 10 12604 Hz, 11 13983 Hz, 12 16885 Hz, 13 21307 Hz, 14 24858 Hz, 15 33144 Hz */
#define APU_DMC_RATE_0  0
#define APU_DMC_RATE_1  1
#define APU_DMC_RATE_2  2
#define APU_DMC_RATE_3  3
#define APU_DMC_RATE_4  4
#define APU_DMC_RATE_5  5
#define APU_DMC_RATE_6  6
#define APU_DMC_RATE_7  7
#define APU_DMC_RATE_8  8
#define APU_DMC_RATE_9  9
#define APU_DMC_RATE_10 10
#define APU_DMC_RATE_11 11
#define APU_DMC_RATE_12 12
#define APU_DMC_RATE_13 13
#define APU_DMC_RATE_14 14
#define APU_DMC_RATE_15 15

#define APU_FRAME_5STEP   0x80
#define APU_FRAME_IRQ_OFF 0x40

#define APU_CH_PULSE1 0
#define APU_CH_PULSE2 1
#define APU_CH_TRI    2
#define APU_CH_NOISE  3
#define APU_CH_DMC    4

void __fastcall__ apu_init(void);
void __fastcall__ apu_mute(void);

void __fastcall__ apu_pulse_hold(uint8 channel, uint16 period, uint8 duty_vol);
void __fastcall__ apu_pulse_fade(uint8 channel, uint16 period, uint8 duty_decay, uint8 len);
void __fastcall__ apu_pulse_pitch(uint8 channel, uint16 period);
void __fastcall__ apu_pulse_volume(uint8 channel, uint8 duty_vol);
void __fastcall__ apu_pulse_sweep(uint8 channel, uint8 sweep);
void __fastcall__ apu_tri_hold(uint16 period);
void __fastcall__ apu_tri_timed(uint16 period, uint8 len);
void __fastcall__ apu_noise_hold(uint8 period, uint8 vol);
void __fastcall__ apu_noise_fade(uint8 period, uint8 decay, uint8 len);
/* Except on AxROM (no fixed bank), a sample lives in the DPCM segment ($C000-$FFFF), each aligned to 64 bytes (.align 64), length 16n+1 bytes (1..4081) */
void __fastcall__ apu_dmc_play(const void *sample, uint16 length, uint8 ctrl);
void __fastcall__ apu_dmc_level(uint8 value);
void __fastcall__ apu_stop(uint8 channel);
/* note 0 = A0 (27.5 Hz) .. 95 = G#8, pulse pitch, from the game's region (NES_REGION); under SYS_ALL from sys_region(); the triangle sounds an octave lower; notes the pulse channel cannot play return 0x7FF */
uint16 __fastcall__ apu_note_period(uint8 note);

#endif

#include <nes/apu.h>
#include <nes/nmi.h>
#include "test.h"

#define CHANNELS (APU_STATUS_PULSE1 | APU_STATUS_PULSE2 | APU_STATUS_TRI | APU_STATUS_NOISE | APU_STATUS_DMC)
#define TONES (APU_STATUS_PULSE1 | APU_STATUS_PULSE2 | APU_STATUS_TRI | APU_STATUS_NOISE)
#define LEN_254 0x08
#define PERIOD_LO 0xFD
#define NOISE_PERIOD 4
#define HELD_FRAMES 20
#define SWEEP APU_PULSE_SWEEP_SET(1, 1, 0)

static void tones(void)
{
    APU_PULSE1_CTRL = APU_PULSE_CTRL_DUTY_50 | APU_PULSE_CTRL_CONST | 8;
    APU_PULSE1_SWEEP = APU_PULSE_SWEEP_NEGATE;
    APU_PULSE1_LO = PERIOD_LO;
    APU_PULSE1_HI = LEN_254;
    APU_PULSE2_CTRL = APU_PULSE_CTRL_DUTY_25 | APU_PULSE_CTRL_CONST | 8;
    APU_PULSE2_SWEEP = APU_PULSE_SWEEP_NEGATE;
    APU_PULSE2_LO = PERIOD_LO;
    APU_PULSE2_HI = LEN_254;
    APU_TRI_CTRL = APU_TRI_CTRL_LINEAR;
    APU_TRI_LO = PERIOD_LO;
    APU_TRI_HI = LEN_254;
    APU_NOISE_CTRL = APU_NOISE_CTRL_CONST | 8;
    APU_NOISE_PERIOD = NOISE_PERIOD;
    APU_NOISE_LEN = LEN_254;
}

static void wait(uint8 frames)
{
    while (frames != 0) {
        nmi_wait();
        --frames;
    }
}

static void expect(uint8 mask, uint8 want, uint8 code)
{
    if ((APU_STATUS & mask) != want) {
        test_fail(code);
    }
}

int main(void)
{
    expect(CHANNELS, 0, 1);

    apu_init();
    expect(CHANNELS, 0, 2);

    tones();
    expect(TONES, TONES, 3);
    wait(3);
    expect(TONES, TONES, 4);

    apu_mute();
    expect(CHANNELS, 0, 5);

    apu_noise_hold(NOISE_PERIOD, 8);
    apu_tri_hold(PERIOD_LO);
    apu_pulse_hold(APU_CH_PULSE2, PERIOD_LO, APU_PULSE_CTRL_DUTY_50 | 8);
    apu_pulse_sweep(APU_CH_PULSE2, SWEEP);
    expect(TONES, APU_STATUS_PULSE2 | APU_STATUS_TRI | APU_STATUS_NOISE, 6);
    wait(HELD_FRAMES);
    expect(TONES, APU_STATUS_PULSE2 | APU_STATUS_TRI | APU_STATUS_NOISE, 7);

    apu_mute();
    expect(CHANNELS, 0, 8);

    apu_pulse_hold(APU_CH_PULSE1, PERIOD_LO, APU_PULSE_CTRL_DUTY_50 | 8);
    apu_pulse_hold(APU_CH_PULSE2, PERIOD_LO, APU_PULSE_CTRL_DUTY_25 | 8);
    apu_tri_hold(PERIOD_LO);
    apu_noise_hold(NOISE_PERIOD, 8);
    expect(TONES, TONES, 9);
    apu_init();
    expect(CHANNELS, 0, 10);

    tones();
    expect(TONES, TONES, 11);
    wait(3);
    expect(TONES, TONES, 12);

    test_pass();
    return 0;
}

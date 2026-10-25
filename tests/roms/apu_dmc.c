#ifndef EXPECT_REGION
#define EXPECT_REGION SYS_NTSC
#endif
#include <nes/apu.h>
#include <nes/nmi.h>
#include "test.h"

#define SAMPLE_LEN 257
#define SAMPLE_ALIGN 63
#define DPCM_START 0xC000
#define LEVEL 64
#if EXPECT_REGION == SYS_PAL
#define ONE_SHOT_FRAMES 25
#else
#define ONE_SHOT_FRAMES 30
#endif
#define SLACK 2
#define DMC_IRQ_FLAG 0x80
#define NOTE_PERIOD 0x1AB

#pragma rodata-name(push, "DPCM")
const uint8 sample[SAMPLE_LEN] = { 0x55 };
#pragma rodata-name(pop)

static uint8 dmc_on(void)
{
    return (APU_STATUS & APU_STATUS_DMC) != 0;
}

static void wait_frames(uint8 count)
{
    while (count != 0) {
        nmi_wait();
        --count;
    }
}

int main(void)
{
    uint8 frame;
    uint8 off = 0;

    apu_init();
    if ((uint16)sample < DPCM_START || ((uint16)sample & SAMPLE_ALIGN) != 0) {
        test_fail(1);
    }
    apu_dmc_level(LEVEL);
    nmi_wait();

    apu_dmc_play(sample, SAMPLE_LEN, APU_DMC_CTRL_IRQ | APU_DMC_RATE_0);
    if (!dmc_on()) {
        test_fail(2);
    }
    for (frame = 1; frame <= ONE_SHOT_FRAMES + SLACK; ++frame) {
        nmi_wait();
        if (off == 0 && !dmc_on()) {
            off = frame;
        }
    }
    if (off == 0 || off > ONE_SHOT_FRAMES + SLACK) {
        test_fail(3);
    }
    if (off < ONE_SHOT_FRAMES - SLACK) {
        test_fail(4);
    }
    if ((APU_STATUS & DMC_IRQ_FLAG) != 0) {
        test_fail(5);
    }

    apu_pulse_hold(APU_CH_PULSE1, NOTE_PERIOD, APU_PULSE_CTRL_DUTY_50);
    if (dmc_on()) {
        test_fail(6);
    }

    apu_dmc_play(sample, SAMPLE_LEN, APU_DMC_CTRL_LOOP | APU_DMC_RATE_0);
    wait_frames(ONE_SHOT_FRAMES + SLACK + SLACK);
    apu_stop(APU_CH_PULSE1);
    if (!dmc_on()) {
        test_fail(7);
    }
    apu_pulse_pitch(APU_CH_PULSE1, NOTE_PERIOD);
    nmi_wait();
    if (!dmc_on()) {
        test_fail(8);
    }
    apu_stop(APU_CH_DMC);
    if (dmc_on()) {
        test_fail(9);
    }

    test_pass();
    return 0;
}

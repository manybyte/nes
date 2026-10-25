#ifndef EXPECT_REGION
#define EXPECT_REGION SYS_NTSC
#endif
#include <nes/apu.h>
#include <nes/nmi.h>
#include "test.h"

#define NOTE_A4 48
#define PULSE_DECAY 4
#define PULSE_LEN 0
#define PULSE_FRAMES 5
#define TRI_LEN 4
#define TRI_FRAMES 20
#define SLACK 2
#define SILENT 0x7FF
#define NOTE_TOP 95

#if EXPECT_REGION == SYS_NTSC
#define NOTE_FIRST 12
#define NOTE_LAST_HIGH 47
#define PERIOD_FIRST 0x7F1
#define PERIOD_LAST_HIGH 0x10C
#define PERIOD_FIRST_LOW 0x0FD
#define PERIOD_A4 0x0FD
#define PERIOD_TOP 0x010
#elif EXPECT_REGION == SYS_DENDY
#define NOTE_FIRST 12
#define NOTE_LAST_HIGH 47
#define PERIOD_FIRST 0x7DE
#define PERIOD_LAST_HIGH 0x10A
#define PERIOD_FIRST_LOW 0x0FB
#define PERIOD_A4 0x0FB
#define PERIOD_TOP 0x010
#else
#define NOTE_FIRST 11
#define NOTE_LAST_HIGH 46
#define PERIOD_FIRST 0x7D1
#define PERIOD_LAST_HIGH 0x108
#define PERIOD_FIRST_LOW 0x0F9
#define PERIOD_A4 0x0EB
#define PERIOD_TOP 0x00F
#endif

static uint8 off_frame(uint8 seen, uint8 status, uint8 bit, uint8 frame)
{
    if (seen == 0 && (status & bit) == 0) {
        return frame;
    }
    return seen;
}

static void check_off(uint8 off, uint8 frames, uint8 early_code, uint8 late_code)
{
    if (off == 0 || off > frames + SLACK) {
        test_fail(late_code);
    }
    if (off < frames - SLACK) {
        test_fail(early_code);
    }
}

static void check_period(uint8 note, uint16 period, uint8 code)
{
    if (apu_note_period(note) != period) {
        test_fail(code);
    }
}

static void check_periods(void)
{
    check_period(0, SILENT, 7);
    check_period(NOTE_FIRST - 1, SILENT, 8);
    check_period(NOTE_FIRST, PERIOD_FIRST, 9);
    check_period(NOTE_LAST_HIGH, PERIOD_LAST_HIGH, 10);
    check_period(NOTE_LAST_HIGH + 1, PERIOD_FIRST_LOW, 11);
    check_period(NOTE_A4, PERIOD_A4, 12);
    check_period(NOTE_TOP, PERIOD_TOP, 13);
}

int main(void)
{
    uint8 status;
    uint8 frame;
    uint8 pulse_off = 0;
    uint8 tri_off = 0;

    check_periods();
    apu_init();
    nmi_wait();
    apu_pulse_fade(APU_CH_PULSE1, apu_note_period(NOTE_A4), APU_PULSE_CTRL_DUTY_50 | PULSE_DECAY, PULSE_LEN);
    apu_tri_timed(apu_note_period(NOTE_A4), TRI_LEN);

    status = APU_STATUS;
    if ((status & APU_STATUS_PULSE1) == 0) {
        test_fail(1);
    }
    if ((status & APU_STATUS_TRI) == 0) {
        test_fail(2);
    }

    for (frame = 1; frame <= TRI_FRAMES + SLACK; ++frame) {
        nmi_wait();
        status = APU_STATUS;
        pulse_off = off_frame(pulse_off, status, APU_STATUS_PULSE1, frame);
        tri_off = off_frame(tri_off, status, APU_STATUS_TRI, frame);
    }

    check_off(pulse_off, PULSE_FRAMES, 3, 4);
    check_off(tri_off, TRI_FRAMES, 5, 6);

    test_pass();
    return 0;
}

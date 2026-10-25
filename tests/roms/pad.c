#include <nes/apu.h>
#include <nes/nmi.h>
#include <nes/pad.h>
#include "test.h"

#define SEQ 0
#define PLAYER 1
#define BUTTONS 2
#define ACK 3
#define SETTLE_FRAMES 2
#define FIRST (PAD_A | PAD_UP | PAD_START)
#define SECOND (PAD_A | PAD_B | PAD_RIGHT)
#define SECOND_DOWN (SECOND & ~FIRST & 0xFF)
#define FIRST_UP (FIRST & ~SECOND & 0xFF)
#define PLAIN_BASE 0x01
#define DMC_BASE 0x41
#define PORT_SHIFT 5
#define FAIL_ALIGN 0x80
#define FAIL_DMC_START 0x81
#define FAIL_DMC_LOOP 0x82
#define FAIL_DMC_STOP 0x83
#define SAMPLE_LEN 257
#define SAMPLE_ALIGN 63
#define DPCM_START 0xC000

#pragma rodata-name(push, "DPCM")
const uint8 sample[SAMPLE_LEN] = { 0x55 };
#pragma rodata-name(pop)

volatile uint8 test_input[4];

static uint8 seq;
static uint8 base;

static uint8 dmc_on(void)
{
    return (APU_STATUS & APU_STATUS_DMC) != 0;
}

static void hold(uint8 port, uint8 buttons)
{
    uint8 frames;

    test_input[PLAYER] = port + 1;
    test_input[BUTTONS] = buttons;
    ++seq;
    test_input[SEQ] = seq;
    while (test_input[ACK] != seq) {
        nmi_wait();
    }
    for (frames = 0; frames < SETTLE_FRAMES; ++frames) {
        nmi_wait();
    }
}

static void expect(uint8 port, uint8 held, uint8 pressed, uint8 released, uint8 code)
{
    pad_poll(port);
    if (pad_held(port) != held) {
        test_fail(base + code);
    }
    if (pad_pressed(port) != pressed) {
        test_fail(base + code + 1);
    }
    if (pad_released(port) != released) {
        test_fail(base + code + 2);
    }
}

static void check_port(uint8 phase, uint8 port)
{
    uint8 other = port ^ 1;

    base = phase + (port << PORT_SHIFT);
    expect(port, 0, 0, 0, 0x00);
    expect(other, 0, 0, 0, 0x04);
    hold(port, FIRST);
    expect(port, FIRST, FIRST, 0, 0x08);
    expect(other, 0, 0, 0, 0x0C);
    nmi_wait();
    expect(port, FIRST, 0, 0, 0x10);
    hold(port, SECOND);
    expect(port, SECOND, SECOND_DOWN, FIRST_UP, 0x14);
    expect(other, 0, 0, 0, 0x18);
    hold(port, 0);
    expect(port, 0, 0, SECOND, 0x1C);
}

int main(void)
{
    apu_init();
    if ((uint16)sample < DPCM_START || ((uint16)sample & SAMPLE_ALIGN) != 0) {
        test_fail(FAIL_ALIGN);
    }
    nmi_wait();

    check_port(PLAIN_BASE, 0);
    check_port(PLAIN_BASE, 1);

    apu_dmc_play(sample, SAMPLE_LEN, APU_DMC_CTRL_LOOP | APU_DMC_RATE_15);
    if (!dmc_on()) {
        test_fail(FAIL_DMC_START);
    }
    check_port(DMC_BASE, 0);
    check_port(DMC_BASE, 1);
    if (!dmc_on()) {
        test_fail(FAIL_DMC_LOOP);
    }
    apu_stop(APU_CH_DMC);
    if (dmc_on()) {
        test_fail(FAIL_DMC_STOP);
    }

    test_pass();
    return 0;
}

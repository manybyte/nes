#include <nes/irq.h>
#include <nes/mapper_mmc3.h>
#include <nes/nmi.h>
#include <nes/oam.h>
#include <nes/ppu.h>
#include "test.h"

#define FIRST 80
#define LINES 40
#define SPR_X 200
#define SPR_TILE 0
#define BG_TILE 1
#define V_LO (FIRST - 4)
#define V_HI (FIRST + 54)
#define STEPS (V_HI - V_LO + 1)
#define SETTLE 2
#define STATUS_HIT 0x40

static uint8 irq_count;
static uint8 hit_bits;
static uint8 hit_map_1[STEPS / 8 + 1];
static uint8 hit_map_2[STEPS / 8 + 1];

static void hook(void)
{
    uint8 n = irq_count;

    ++irq_count;
    if (n < 8 && (PPU_STATUS & STATUS_HIT) != 0) {
        hit_bits |= (uint8)(1 << n);
    }
    if (n == 0) {
        mmc3_irq_next(LINES);
    } else {
        mmc3_irq_next(0);
    }
}

static void patterns(void)
{
    uint8 i;

    (void)PPU_STATUS;
    PPU_ADDR = 0;
    PPU_ADDR = BG_TILE * 16;
    for (i = 0; i < 8; ++i) {
        PPU_DATA = 0xFF;
    }
    PPU_ADDR = 0x10;
    PPU_ADDR = 0;
    PPU_DATA = 0xFF;
    for (i = 0; i < 15; ++i) {
        PPU_DATA = 0;
    }
}

static void nametable(void)
{
    uint16 i;

    PPU_ADDR = 0x20;
    PPU_ADDR = 0;
    for (i = 0; i < 1024; ++i) {
        PPU_DATA = BG_TILE;
    }
}

static int last_set(const uint8 *map)
{
    uint8 i;
    bool cleared = false;
    int last = -1;

    for (i = 0; i < STEPS; ++i) {
        if ((map[i >> 3] & (1 << (i & 7))) != 0) {
            if (cleared) {
                return -2;
            }
            last = i;
        } else {
            cleared = true;
        }
    }
    return last;
}

int main(void)
{
    uint8 v;
    uint8 i;
    uint8 frame;
    int t1;
    int t2;
    int latency;
    int gap;

    patterns();
    nametable();
    irq_set_hook(hook);
    mmc3_irq_at(FIRST);
    ppu_set_ctrl(PPU_CTRL_NMI | PPU_CTRL_SPR_1000);
    ppu_on();
    irq_on();
    for (v = V_LO; v <= V_HI; ++v) {
        oam_clear();
        oam_spr(SPR_X, v, SPR_TILE, 0);
        nmi_delay(SETTLE);
        frame = nmi_frames();
        irq_count = 0;
        hit_bits = 0;
        while (nmi_frames() == frame) {
        }
        if (irq_count < 2) {
            test_fail(1);
        }
        if (irq_count > 2) {
            test_fail(2);
        }
        i = v - V_LO;
        if ((hit_bits & 1) != 0) {
            hit_map_1[i >> 3] |= (uint8)(1 << (i & 7));
        }
        if ((hit_bits & 2) != 0) {
            hit_map_2[i >> 3] |= (uint8)(1 << (i & 7));
        }
    }
    irq_off();
    mmc3_irq_off();
    t1 = last_set(hit_map_1);
    if (t1 < 1 || t1 > STEPS - 2) {
        test_fail(3);
    }
    t2 = last_set(hit_map_2);
    if (t2 < 1 || t2 > STEPS - 2) {
        test_fail(4);
    }
    latency = V_LO + t1 + 1 - FIRST;
    if (latency < 1 || latency > 6) {
        test_fail(5);
    }
    gap = t2 - t1;
    if (gap < LINES + latency) {
        test_fail(6);
    }
    if (gap > LINES + latency + 1) {
        test_fail(7);
    }
    test_pass();
    return 0;
}

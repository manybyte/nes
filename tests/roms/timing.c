#include <nes/nmi.h>
#include <nes/ppu.h>
#include <nes/pal.h>
#include <nes/oam.h>
#include <nes/vram.h>
#include <nes/vbuf.h>
#include <string.h>
#include "test.h"

#define TILE_ZERO 0x30
#define BLANK 0x00
#define NT_TILES 960
#define AT_BYTES 64
#define SPRITES 64
#define HIT_X 100
#define HIT_Y 99
#define WARM_FRAMES 4
#define FRAMES 30
#define RUN_BYTES 123
#define FILL_ROW 20
#define BLACK 0x0F
#define WHITE 0x30
#define SPR_COLOR 17
#define BG_COLOR 1
#define VBLANK_CYCLES 2273
#define GAME_RESERVE 250
#define LIBRARY_BUDGET (VBLANK_CYCLES - GAME_RESERVE)
#define NMI_ENTRY_CYCLES 7
#define PROBE_DELAY (VBLANK_CYCLES - LIBRARY_BUDGET - NMI_ENTRY_CYCLES)
#define READ_CYCLE 3
#define LOOP_SETUP_CYCLES 1
#define LOOP_CYCLES 5
#define NOP_CYCLES 2
#define PROBE_BURN (PROBE_DELAY - READ_CYCLE - LOOP_SETUP_CYCLES)
#define PROBE_ODD ((PROBE_BURN % LOOP_CYCLES) & 1)
#define PROBE_LOOPS (PROBE_BURN / LOOP_CYCLES - PROBE_ODD)
#define PROBE_NOPS ((PROBE_BURN % LOOP_CYCLES + LOOP_CYCLES * PROBE_ODD) / NOP_CYCLES)
#define PROBE_LAST (27 + PROBE_NOPS)
#define MASK_ON (PPU_MASK_BG | PPU_MASK_SPR | PPU_MASK_BG_LEFT | PPU_MASK_SPR_LEFT)

uint8 timing_seen;
uint8 timing_before;

static uint8 run[RUN_BYTES];

static void fill_vbuf(void)
{
    uint16 addr = PPU_NT_ADDR(0, 0, FILL_ROW);

    vbuf_write(addr, run, RUN_BYTES);
    if (vbuf_free() != 0) {
        test_fail(1);
    }
    vbuf_put(addr + RUN_BYTES, TILE_ZERO);
    if (vbuf_free() != 0) {
        test_fail(1);
    }
}

static void full_frame(uint8 frame)
{
    fill_vbuf();
    pal_col(BG_COLOR, frame & 1 ? WHITE : WHITE - 0x10);
    nmi_wait();
}

int main(void)
{
    uint8 i;

    memset(run, TILE_ZERO, RUN_BYTES);
    vram_addr(PPU_NT_ADDR(0, 0, 0));
    vram_fill(TILE_ZERO, NT_TILES);
    vram_fill(BLANK, AT_BYTES);
    pal_col(0, BLACK);
    pal_col(BG_COLOR, WHITE);
    pal_col(SPR_COLOR, WHITE);

    oam_clear();
    oam_spr(HIT_X, HIT_Y, TILE_ZERO, 0);
    for (i = 1; i < SPRITES; ++i) {
        oam_spr(i << 2, 16 + (i & 0x1F) * 6, TILE_ZERO, 0);
    }
    if (oam_get() != 0) {
        test_fail(2);
    }

    ppu_on();
    if (ppu_get_mask() != MASK_ON) {
        test_fail(3);
    }

    for (i = 0; i < WARM_FRAMES; ++i) {
        full_frame(i);
    }
    timing_seen = 0;
    timing_before = 0;
    for (i = 0; i < FRAMES; ++i) {
        full_frame(i);
    }
    if (timing_seen != FRAMES) {
        test_fail(4);
    }
    if (timing_before != FRAMES) {
        test_fail(5);
    }

    ppu_set_mask(PPU_MASK_BG);
    if (ppu_get_mask() != PPU_MASK_BG) {
        test_fail(6);
    }

    test_pass();
    return 0;
}

#pragma code-name (push, "NMI_MAP")
void timing_probe(void)
{
    asm("ldx #%b", PROBE_LOOPS);
burn:
    asm("dex");
    asm("bne %g", burn);
#if PROBE_NOPS > 0
    asm("nop");
#endif
#if PROBE_NOPS > 1
    asm("nop");
#endif
#if PROBE_NOPS > 2
    asm("nop");
#endif
#if PROBE_NOPS > 3
    asm("nop");
#endif
    asm("lda $2002");
    asm("asl a");
    asm("asl a");
    asm("lda _timing_before");
    asm("adc #0");
    asm("sta _timing_before");
    asm("inc _timing_seen");
    asm("lda #>(_timing_probe + %b)", PROBE_LAST);
    asm("pha");
    asm("lda #<(_timing_probe + %b)", PROBE_LAST);
    asm("pha");
}
#pragma code-name (pop)

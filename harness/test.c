#include <nes/nmi.h>
#include <nes/ppu.h>
#include "test.h"

#define TEST_PASS 0x50
#define TEST_FAIL 0x46
#define PALETTE 0x3F00
#define TEXT_AT PPU_NT_ADDR(0, 2, 2)
#define BLACK 0x0F
#define WHITE 0x30

uint8 test_result;
uint8 test_code;

static const char HEX[] = "0123456789ABCDEF";

static void wait_frame(void)
{
    uint8 frame = nmi_frames();
    while (nmi_frames() == frame) {
    }
}

static void address(uint16 vram)
{
    PPU_ADDR = vram >> 8;
    PPU_ADDR = vram & 0xFF;
}

static void finish(const char *text, uint8 result, uint8 code)
{
    PPU_MASK = 0;
    address(PALETTE);
    PPU_DATA = BLACK;
    PPU_DATA = WHITE;
    address(TEXT_AT);
    while (*text != 0) {
        PPU_DATA = *text;
        ++text;
    }
    if (result == TEST_FAIL) {
        PPU_DATA = ' ';
        PPU_DATA = HEX[code >> 4];
        PPU_DATA = HEX[code & 15];
    }
    PPU_CTRL = PPU_CTRL_NMI;
    PPU_SCROLL = 0;
    PPU_SCROLL = 0;
    wait_frame();
    PPU_MASK = PPU_MASK_BG | PPU_MASK_BG_LEFT;
    wait_frame();
    wait_frame();
    test_code = code;
    test_result = result;
    for (;;) {
    }
}

void test_pass(void)
{
    finish("PASS", TEST_PASS, 0);
}

void test_fail(uint8 code)
{
    finish("FAIL", TEST_FAIL, code);
}

#include <nes/board.h>
#include <nes/irq.h>
#include <nes/nmi.h>
#include <nes/pad.h>
#include <nes/ppu.h>
#include <nes/raster.h>
#include <nes/split.h>
#include <nes/vbuf.h>
#include <nes/vram.h>
#include <nes/wram.h>

volatile uint8 result;
static volatile uint8 interrupts;
static uint8 block[130], output[8];
static const uint8 encoded[] = {255, 0, 42, 255, 2, 255, 0};
static const uint8 malformed[] = {255, 255, 1, 255, 0};
#define CHECK(n, cond) do { if (!(cond)) return n; } while (0)

static uint8 peek(uint16 addr)
{
    vram_addr(addr);
    vram_read(output, 1);
    return output[0];
}

static void irq(void)
{
    ++interrupts;
    raster_next(interrupts == 1 ? 48 : 0);
}

static uint8 run(void)
{
    uint8 i;
    vbuf_stream job;
    vram_inc(false);
    vram_addr(0x2000);
    vram_fill(0x55, 256);
    vram_addr(0x2000);
    CHECK(1, !vram_unrle_checked(encoded, sizeof(encoded) - 1, 4));
    CHECK(2, !vram_unrle_checked(encoded, sizeof(encoded), 3));
    CHECK(3, !vram_unrle_checked(malformed, sizeof(malformed), 8));
    CHECK(43, !vram_unrle_checked((const uint8 *)0xffff, 3, 4));
    CHECK(4, peek(0x2000) == 0x55);
    vram_addr(0x2000);
    CHECK(5, vram_unrle_checked(encoded, sizeof(encoded), 4));
    CHECK(6, !peek(0x2000) && peek(0x2001) == 42 &&
             peek(0x2003) == 42 && peek(0x2004) == 0x55);

    for (i = 0; i < sizeof(block); ++i) block[i] = i;
    CHECK(7, !vbuf_try_fill(0x2000, 1, 0) && !vbuf_try_write(0x2000, block, 124));
    CHECK(8, vbuf_free() == VBUF_SIZE && vbuf_try_fill_v(0x2001, 12, 3));
    CHECK(9, vbuf_try_write_v(0x2002, block, 3) && vbuf_try_put(0x2003, 77));
    nmi_wait();
    CHECK(10, peek(0x2001) == 12 && peek(0x2041) == 12 &&
              peek(0x2042) == 2 && peek(0x2003) == 77);
    job.addr = 0x2100;
    job.src = block;
    job.remaining = sizeof(block);
    job.vertical = 0;
    CHECK(11, !vbuf_stream_step(&job, 0) && vbuf_stream_step(&job, 255) == 123);
    CHECK(12, !vbuf_free() && !vbuf_try_put(0x2000, 0) &&
              !vbuf_stream_step(&job, 123) && job.remaining == 7);
    nmi_wait();
    CHECK(13, vbuf_stream_step(&job, 7) == 7 && !job.remaining && job.addr == 0x2182);
    nmi_wait();
    CHECK(14, peek(0x217a) == 122 && peek(0x2181) == 129);
    job.addr = 0x2200;
    job.src = block;
    job.remaining = 3;
    job.vertical = 1;
    CHECK(15, vbuf_stream_step(&job, 2) == 2 && job.addr == 0x2240);
    CHECK(16, vbuf_stream_step(&job, 1) == 1 && !job.remaining);
    nmi_wait();
    CHECK(17, peek(0x2220) == 1 && peek(0x2240) == 2);
    CHECK(38, vbuf_try_fill(0x2300, 15, 2));
    vbuf_fill_v(0x2302, 16, 2);
    nmi_wait();
    CHECK(39, peek(0x2301) == 15 && peek(0x2322) == 16);
    CHECK(18, !split_scroll_timeout(0, 0, 0) && !split_scroll_timeout(1, 2, 300));
    CHECK(19, !pad_poll_bounded(2, 8) && !pad_poll_bounded(0, 1));
    CHECK(20, pad_poll_bounded(0, 2) && pad_poll_bounded(1, 4));
    CHECK(21, !pad_zapper(2));
    output[0] = 0x85;
    CHECK(37, !pad_four_score(output) && output[0] == 0x85);

    if ((nes_board.mapper == 1 || nes_board.mapper == 4 || nes_board.mapper == 5 || nes_board.mapper == 10) && nes_board.wram_shift) {
        uint8 banks = 1 << (nes_board.wram_shift - 7);
        CHECK(22, wram_banks() == banks);
        CHECK(23, wram_kind() == ((nes_board.flags & BOARD_BATTERY) ?
                  WRAM_BATTERY : WRAM_VOLATILE));
        CHECK(24, !wram_enable(banks) && wram_enable(0) && wram_disable());
        for (i = 0; i < banks; ++i) {
            block[0] = 0x20 + i;
            CHECK(41, wram_write(i, 0, block, 1));
        }
        for (i = 0; i < banks; ++i) {
            CHECK(42, wram_read(i, 0, output, 1) && output[0] == 0x20 + i);
        }
        CHECK(25, wram_write(0, 0x1ffe, encoded, 2));
        CHECK(40, !wram_write(0, 0, block, 0) &&
                  !wram_write(0, 0, (const void *)0xffff, 2) &&
                  !wram_write(0, 0, (const void *)0x6000, 1));
        CHECK(26, !wram_write(banks, 0x1ffe, block, 2) &&
                  !wram_write(0, 0x1fff, block, 2) &&
                  !wram_write(0, 0x1ffe, block, 0xffff));
        CHECK(27, !wram_read(0, 0xffff, output, 2) &&
                  !wram_read(0, 0, (void *)0x7ff, 2));
        CHECK(28, wram_read(0, 0x1ffe, output, 2) && output[0] == 255 && !output[1]);
    } else {
        CHECK(29, !wram_banks() && !wram_kind() && !wram_enable(0) && !wram_disable());
        CHECK(30, !wram_write(0, 0, block, 1) && !wram_read(0, 0, output, 1));
    }
    if (nes_board.flags & BOARD_IRQ) {
        CHECK(31, !raster_at(240) && !raster_next(255));
        irq_set_hook(irq);
        ppu_set_ctrl(PPU_CTRL_SPR_1000);
        CHECK(32, raster_at(64));
        irq_on();
        ppu_on();
        nmi_wait();
        CHECK(33, interrupts == 2);
        CHECK(34, raster_off());
        nmi_wait();
        irq_off();
        CHECK(35, interrupts == 2);
    } else {
        CHECK(36, !raster_at(32) && !raster_next(1) && !raster_off());
    }
    return 0x50;
}

int main(void)
{
    result = run();
    for (;;) {}
}

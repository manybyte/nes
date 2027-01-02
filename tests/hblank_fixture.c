#include <nes/nmi.h>
#include <nes/oam.h>
#include <nes/ppu.h>
#include <nes/vram.h>
#include <nes/hblank.h>
#include <nes/irq.h>
#include <nes/chr.h>
extern const raster_program effects;
volatile uint8 result, passed, failed, scratch;
raster_scroll_values scroll_values;
int main(void)
{
    uint8 n;
    ppu_off();
    if (raster_set(0) || raster_run()) { result=3; for (;;) {} }
#ifdef RASTER_TEST_MMC3
    ppu_set_ctrl(0x88);
#elif defined(RASTER_TEST_MMC5)
    ppu_set_ctrl(0xA0);
    if (!mmc5_chr_mode(3)) { result=2; for (;;) {} }
#else
    ppu_set_ctrl(0x80);
#endif
    if (!raster_scroll_prepare(&scroll_values, 511, 479) || scroll_values.high != 12 || scroll_values.low != 0xbf || raster_scroll_prepare(&scroll_values, 512, 0)) { result=4; for (;;) {} }
    if (!raster_scroll_prepare(&scroll_values, 0, 0) || !raster_set(&effects)) { result=1; for (;;) {} }
#ifdef RASTER_TEST_RAM
    vram_addr(0);
    vram_fill(0xff, 8);
    vram_fill(0, 8);
#endif
    vram_addr(0x2000);
    vram_fill(0, 1024);
    vram_addr(0x3f00);
    vram_fill(0x21, 32);
    oam_clear();
    if (raster_marker() != 0xffff) {
        OAM_BUF[0].x = (uint8)raster_marker();
        OAM_BUF[0].y = (uint8)(raster_marker() >> 8) - 1;
    }
    OAM_BUF[0].tile = 0;
    OAM_BUF[0].attr = 0;
    ppu_scroll(0,0);
    irq_on();
    ppu_set_mask(0x1e);
    for (;;) {
        nmi_wait();
        n = nmi_frame_count & 15;
        while(n--) ++scratch;
        if(raster_run()) ++passed; else ++failed;
        if (passed == 120) {
            if (raster_marker() != 0xffff) {
                OAM_BUF[0].y = 0xff;
                nmi_wait();
                if (raster_run()) { result=5; for (;;) {} }
            }
            raster_stop();
            nmi_wait();
            result = !raster_run() && raster_marker() == 0xffff ? 0x50 : 6;
            for (;;) nmi_wait();
        }
    }
}

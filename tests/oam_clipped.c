#include <nes/oam.h>
#include <nes/ppu.h>
#include <nes/nmi.h>
#include <nes/vram.h>

volatile uint8 result, phase;
extern const uint8 long_clip[], capacity_clip[];
void asm_clip_test(void);

static const uint8 pair[] = {0,0,2,0, 8,8,4,0x40, 0x80};
static const uint8 single[] = {0,0,2,0, 0x80};
static const uint8 empty[] = {0x80};
static const uint8 extreme[] = {0x81,0x80,2,0, 0x7f,0x7f,4,0x80, 0x80};
static const uint8 left_clip[] = {0,0,2,0, 7,0,2,0, 8,0,2,0, 0x80};
static const oam_clip_bounds mask8 = {1,255,8,238};
static const oam_clip_bounds mask16 = {1,255,0,238};
static const oam_clip_bounds inset = {10,20,30,40};
static const oam_clip_bounds bad_y = {0,255,0,255};
static const oam_clip_bounds inverted = {20,10,30,40};
static const uint8 pal[32] = {
    0x0f,0x30,0x20,0x10, 0x0f,0x30,0x20,0x10,
    0x0f,0x30,0x20,0x10, 0x0f,0x30,0x20,0x10,
    0x0f,0x30,0x20,0x10, 0x0f,0x30,0x20,0x10,
    0x0f,0x30,0x20,0x10, 0x0f,0x30,0x20,0x10
};

#define CHECK(n, cond) do { if (!(cond)) return n; } while (0)
#define ENTRY(i, yy, tt, aa, xx) (OAM_BUF[i].y==(yy) && OAM_BUF[i].tile==(tt) && OAM_BUF[i].attr==(aa) && OAM_BUF[i].x==(xx))

static uint8 run(void)
{
    uint8 i;
    oam_clear();
    oam_meta_spr_clipped(-8,10,pair);
    CHECK(1, oam_get()==4 && ENTRY(0,17,4,0x40,0));
    oam_clear();
    oam_meta_spr_clipped(10,-7,pair);
    CHECK(2, oam_get()==4 && ENTRY(0,0,4,0x40,18));
    oam_clear();
    oam_meta_spr_clipped(250,10,pair);
    CHECK(3, oam_get()==4 && ENTRY(0,9,2,0,250));
    oam_clear();
    oam_meta_spr_clipped(10,235,pair);
    CHECK(4, oam_get()==4 && ENTRY(0,234,2,0,10));
    oam_clear();
    oam_meta_spr_clipped(-8,-7,pair);
    CHECK(5, oam_get()==4 && ENTRY(0,0,4,0x40,0));
    oam_clear();
    oam_meta_spr_clipped(-100,10,pair);
    oam_meta_spr_clipped(256,10,pair);
    oam_meta_spr_clipped(10,-100,pair);
    oam_meta_spr_clipped(10,240,pair);
    oam_meta_spr_clipped((-32767-1),10,pair);
    oam_meta_spr_clipped(32767,10,pair);
    oam_meta_spr_clipped(10,(-32767-1),pair);
    oam_meta_spr_clipped(10,32767,pair);
    oam_meta_spr_clipped(10,10,empty);
    CHECK(6, !oam_get() && !oam_full() && OAM_BUF[0].y==0xff);
    oam_meta_spr_clipped(127,129,extreme);
    CHECK(7, oam_get()==4 && ENTRY(0,0,2,0,0));
    oam_clear();
    oam_meta_spr_clipped(-127,-126,extreme);
    CHECK(8, oam_get()==4 && ENTRY(0,0,4,0x80,0));
    oam_clear();
    oam_meta_spr_clipped(382,367,extreme);
    CHECK(9, oam_get()==4 && ENTRY(0,238,2,0,255));

    oam_clear();
    oam_meta_spr_clipped(0,129,long_clip);
    CHECK(10, oam_get()==8 && ENTRY(0,0,2,0,0) && ENTRY(1,128,2,0x40,1));
    oam_hide_rest();
    CHECK(11, OAM_BUF[2].y==0xff && OAM_BUF[63].y==0xff);

    oam_clear();
    oam_spr(33,44,55,0x20);
    oam_set(4);
    oam_meta_spr_clipped(10,20,capacity_clip);
    CHECK(12, oam_full() && !oam_get() && ENTRY(0,44,55,0x20,33));
    for(i=1;i<64;++i) CHECK(13, ENTRY(i,19,2,0x80,10));
    oam_meta_spr_clipped(90,90,pair);
    oam_meta_spr_clipped_bounds(90,90,pair,&mask16);
    oam_hide_rest();
    CHECK(14, ENTRY(0,44,55,0x20,33) && ENTRY(63,19,2,0x80,10));
    oam_set(252);
    oam_meta_spr_clipped(-8,1,pair);
    CHECK(15, oam_full() && ENTRY(63,8,4,0x40,0));
    oam_clear();
    oam_meta_spr_clipped(1,1,capacity_clip);
    CHECK(16, oam_full() && !oam_get() && ENTRY(0,0,2,0x80,1) && ENTRY(63,0,2,0x80,1));

    oam_clear();
    oam_size(false);
    oam_meta_spr_clipped_bounds(0,8,left_clip,&mask8);
    CHECK(17, !oam_get() && !(ppu_get_ctrl()&PPU_CTRL_SPR_8X16));
    oam_meta_spr_clipped_bounds(0,9,left_clip,&mask8);
    CHECK(18, oam_get()==8 && ENTRY(0,8,2,0,7) && ENTRY(1,8,2,0,8));
    oam_clear();
    oam_size(true);
    oam_meta_spr_clipped_bounds(0,8,left_clip,&mask16);
    CHECK(19, oam_get()==8 && ENTRY(0,7,2,0,7) && ENTRY(1,7,2,0,8) && (ppu_get_ctrl()&PPU_CTRL_SPR_8X16));
    oam_clear();
    oam_meta_spr_clipped_bounds(10,31,single,&inset);
    oam_meta_spr_clipped_bounds(20,41,single,&inset);
    oam_meta_spr_clipped_bounds(9,31,single,&inset);
    oam_meta_spr_clipped_bounds(21,31,single,&inset);
    oam_meta_spr_clipped_bounds(10,30,single,&inset);
    oam_meta_spr_clipped_bounds(10,42,single,&inset);
    oam_meta_spr_clipped_bounds(15,35,single,&inverted);
    CHECK(20, oam_get()==8 && ENTRY(0,30,2,0,10) && ENTRY(1,40,2,0,20));
    oam_meta_spr_clipped_bounds(0,240,single,&bad_y);
    CHECK(21, oam_get()==8 && bad_y.max_oam_y==255);

    oam_clear();
    asm_clip_test();
    CHECK(22, oam_get()==4 && ENTRY(0,0,4,0x40,0));
    oam_meta_spr(250,250,pair);
    CHECK(23, oam_get()==12 && ENTRY(1,250,2,0,250) && ENTRY(2,2,4,0x40,2));
    oam_spr_x=99; oam_spr_y=77; oam_spr_tile=3;
    oam_spr_fast(0x80);
    CHECK(24, oam_get()==16 && ENTRY(3,77,3,0x80,99));
    return 0x50;
}

static void display(bool tall, bool left_mask)
{
    oam_clear();
    oam_size(tall);
    ppu_set_mask(PPU_MASK_SPR | (left_mask ? 0 : PPU_MASK_SPR_LEFT));
    // Origin 0 is physically representable for X; Y=0 is not.
    if (left_mask) {
        oam_meta_spr_clipped_bounds(0,1,left_clip,&mask16);
    } else {
        oam_meta_spr_clipped(-8,1,left_clip);
    }
    oam_meta_spr_clipped(254,30,single);
    oam_meta_spr_clipped(100,238,single);
    oam_meta_spr_clipped(150,0,single);
    oam_meta_spr_clipped(170,-1,single);
    oam_hide_rest();
    nmi_wait();
}

int main(void)
{
    uint8 mode;
    result=run();
    if(result!=0x50)for(;;){}
    ppu_off();
    vram_addr(0x3f00);
    vram_write(pal,sizeof(pal));
    for(;;) {
        for(mode=0;mode<4;++mode) {
            display(mode&1, mode&2);
            phase=mode+1;
            // Hold each visible case over several complete rendered frames.
            nmi_delay(4);
        }
    }
}

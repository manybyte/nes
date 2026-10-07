#ifndef NES_PPU_H
#define NES_PPU_H
#include <nes/sys.h>

#define PPU_CTRL   (*(volatile uint8 *)0x2000)
#define PPU_MASK   (*(volatile uint8 *)0x2001)
#define PPU_STATUS (*(volatile uint8 *)0x2002)
#define PPU_SCROLL (*(volatile uint8 *)0x2005)
#define PPU_ADDR   (*(volatile uint8 *)0x2006)
#define PPU_DATA   (*(volatile uint8 *)0x2007)

#define PPU_CTRL_INC32    0x04
#define PPU_CTRL_SPR_1000 0x08
#define PPU_CTRL_BG_1000  0x10
#define PPU_CTRL_SPR_8X16 0x20
#define PPU_CTRL_NMI      0x80

#define PPU_MASK_GRAY     0x01
#define PPU_MASK_BG_LEFT  0x02
#define PPU_MASK_SPR_LEFT 0x04
#define PPU_MASK_BG       0x08
#define PPU_MASK_SPR      0x10
#define PPU_MASK_EMPH_R   0x20
#define PPU_MASK_EMPH_G   0x40
#define PPU_MASK_EMPH_B   0x80

#define PPU_NT_ADDR(nt, x, y) (0x2000 + (nt) * 0x400 + (y) * 32 + (x))
#define PPU_AT_ADDR(nt)       (0x23C0 + (nt) * 0x400)

void __fastcall__ ppu_on(void);
void __fastcall__ ppu_off(void);
void __fastcall__ ppu_set_mask(uint8 mask);
uint8 __fastcall__ ppu_get_mask(void);
void __fastcall__ ppu_set_ctrl(uint8 ctrl);
uint8 __fastcall__ ppu_get_ctrl(void);
void __fastcall__ ppu_scroll(uint16 x, uint16 y);

#endif

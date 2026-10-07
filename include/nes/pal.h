#ifndef NES_PAL_H
#define NES_PAL_H
#include <nes/sys.h>

void __fastcall__ pal_all(const uint8 *pal);
void __fastcall__ pal_bg(const uint8 *pal);
void __fastcall__ pal_spr(const uint8 *pal);
void __fastcall__ pal_col(uint8 index, uint8 color);
void __fastcall__ pal_clear(void);
void __fastcall__ pal_bright(uint8 level);

#endif

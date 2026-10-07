#ifndef NES_VRAM_H
#define NES_VRAM_H
#include <nes/sys.h>

void __fastcall__ vram_addr(uint16 addr);
void __fastcall__ vram_put(uint8 value);
void __fastcall__ vram_fill(uint8 value, uint16 len);
void __fastcall__ vram_write(const void *src, uint16 len);
void __fastcall__ vram_read(void *dst, uint16 len);
void __fastcall__ vram_inc(bool by32);
void __fastcall__ vram_unrle(const uint8 *data);

#endif

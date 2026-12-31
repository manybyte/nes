#ifndef NES_VRAM_H
#define NES_VRAM_H
#include <nes/sys.h>

void __fastcall__ vram_addr(uint16 addr);
void __fastcall__ vram_put(uint8 value);
void __fastcall__ vram_fill(uint8 value, uint16 len);
void __fastcall__ vram_write(const void *src, uint16 len);
/* Rendering off, no concurrent PPU access. Set address and increment
   (+1 or +32) first. Zero length leaves the PPU address unchanged.
   read primes the buffer once (pattern/nametable, len+1 increments).
   read_raw performs exactly len reads (palette on supporting PPUs,
   mask the result with 0x3F). Keep reads within one address class. */
void __fastcall__ vram_read_raw(void *dst, uint16 len);
void __fastcall__ vram_read(void *dst, uint16 len);
void __fastcall__ vram_inc(bool by32);
void __fastcall__ vram_unrle(const uint8 *data);

/* Check the entire tagged stream through its terminator before writing.
   Source must remain stable. Limits count input bytes and decoded bytes. */
bool __fastcall__ vram_unrle_checked(const uint8 *data, uint16 size, uint16 limit);

#endif

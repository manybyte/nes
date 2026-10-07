#ifndef NES_VBUF_H
#define NES_VBUF_H
#include <nes/sys.h>

#define VBUF_SIZE 128

void __fastcall__ vbuf_put(uint16 addr, uint8 value);
void __fastcall__ vbuf_write(uint16 addr, const void *src, uint8 len);
void __fastcall__ vbuf_write_v(uint16 addr, const void *src, uint8 len);
void __fastcall__ vbuf_fill(uint16 addr, uint8 value, uint8 len);
uint8 __fastcall__ vbuf_free(void);

#endif

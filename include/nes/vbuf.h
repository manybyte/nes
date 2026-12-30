#ifndef NES_VBUF_H
#define NES_VBUF_H
#include <nes/sys.h>

#define VBUF_SIZE 128

void __fastcall__ vbuf_put(uint16 addr, uint8 value);
void __fastcall__ vbuf_write(uint16 addr, const void *src, uint8 len);
void __fastcall__ vbuf_write_v(uint16 addr, const void *src, uint8 len);
void __fastcall__ vbuf_fill(uint16 addr, uint8 value, uint8 len);
uint8 __fastcall__ vbuf_free(void);

#define VBUF_HEAD 5
void __fastcall__ vbuf_fill_v(uint16 addr, uint8 value, uint8 len);

/* Mainline only. False means zero length or too little room, with no
   partial write. Provide a valid source and PPU address. */
bool __fastcall__ vbuf_try_put(uint16 addr, uint8 value);
bool __fastcall__ vbuf_try_write(uint16 addr, const void *src, uint8 len);
bool __fastcall__ vbuf_try_write_v(uint16 addr, const void *src, uint8 len);
bool __fastcall__ vbuf_try_fill(uint16 addr, uint8 value, uint8 len);
bool __fastcall__ vbuf_try_fill_v(uint16 addr, uint8 value, uint8 len);

/* Queue one chunk before nmi_wait. Returns bytes copied this call.
   Keep the source mapped while stepping. No internal frame wait. */
typedef struct {
    uint16 addr;
    const uint8 *src;
    uint16 remaining;
    uint8 vertical;
} vbuf_stream;
uint8 __fastcall__ vbuf_stream_step(vbuf_stream *stream, uint8 budget);

#endif

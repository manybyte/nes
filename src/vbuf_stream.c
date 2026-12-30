#define NES_LIBRARY 1
#include <nes/vbuf.h>

uint8 __fastcall__ vbuf_stream_step(vbuf_stream *stream, uint8 budget)
{
    uint8 count = vbuf_free();
    if (count <= VBUF_HEAD || !budget || !stream || !stream->remaining) return 0;
    count -= VBUF_HEAD;
    if (count > budget) count = budget;
    if (count > stream->remaining) count = (uint8)stream->remaining;
    if (stream->vertical) {
        if (!vbuf_try_write_v(stream->addr, stream->src, count)) return 0;
        stream->addr += (uint16)count << 5;
    } else {
        if (!vbuf_try_write(stream->addr, stream->src, count)) return 0;
        stream->addr += count;
    }
    stream->src += count;
    stream->remaining -= count;
    return count;
}

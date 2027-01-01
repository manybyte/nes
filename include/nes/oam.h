#ifndef NES_OAM_H
#define NES_OAM_H
#include <nes/sys.h>

typedef struct { uint8 y, tile, attr, x; } oam_entry;

#define OAM_BUF    ((oam_entry *)0x0200)
#define OAM_FLIP_H 0x40
#define OAM_FLIP_V 0x80
#define OAM_BEHIND 0x20

/* Cursor is a byte offset. It wraps at 64 sprites, then appends and
   hide_rest are ignored until clear or set. set(4) reserves sprite 0.
   Metasprites use dx,dy,tile,attr records and a final dx=$80. Coordinates
   wrap modulo 256 without clipping. Excess records are dropped. */
bool __fastcall__ oam_full(void);
void __fastcall__ oam_clear(void);
void __fastcall__ oam_spr(uint8 x, uint8 y, uint8 tile, uint8 attr);
void __fastcall__ oam_meta_spr(uint8 x, uint8 y, const uint8 *data);

/* Optional signed physical-screen placement (physical Y, not OAM Y).
   Individual hardware sprite origins outside X=0..255 or Y=1..239
   are omitted. A valid origin at the right/bottom edge is clipped by
   the PPU. The bounds variant further restricts inclusive OAM origins;
   use display mask and sprite height to derive the limits. */
typedef struct {
    uint8 min_x, max_x, min_oam_y, max_oam_y;
} oam_clip_bounds;
void __fastcall__ oam_meta_spr_clipped(int16 x, int16 y, const uint8 *data);
void __fastcall__ oam_meta_spr_clipped_bounds(int16 x, int16 y,
    const uint8 *data, const oam_clip_bounds *bounds);

extern uint8 oam_spr_x;
extern uint8 oam_spr_y;
extern uint8 oam_spr_tile;
#pragma zpsym("oam_spr_x")
#pragma zpsym("oam_spr_y")
#pragma zpsym("oam_spr_tile")
void __fastcall__ oam_spr_fast(uint8 attr);
void __fastcall__ oam_hide_rest(void);
uint8 __fastcall__ oam_get(void);
void __fastcall__ oam_set(uint8 index);
void __fastcall__ oam_size(bool tall);

#endif

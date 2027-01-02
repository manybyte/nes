#ifndef NES_CHR_H
#define NES_CHR_H
#include <nes/bank.h>

/* Slot = PPU address / window size. Bank numbers use that window's size.
   An unsupported operation has no entry in the selected mapper archive.
   False means the request is outside the window, capacity or current mode. */
#define CHR_BANK_UNKNOWN 0xFF
#define CHR_ROLE_SHARED 0
#define CHR_ROLE_BACKGROUND 1
#define CHR_ROLE_SPRITE 2

/* Use the game's selected mapper value in preprocessor conditions. */
#define CHR_HAS_1K(mapper) ((mapper) == 4 || (mapper) == 5)
#define CHR_HAS_2K(mapper) CHR_HAS_1K(mapper)
#define CHR_HAS_4K(mapper) (CHR_HAS_1K(mapper) || (mapper) == 1 || (mapper) == 9 || (mapper) == 10)
#define CHR_HAS_LATCHES(mapper) ((mapper) == 9 || (mapper) == 10)
#define CHR_HAS_ROLES(mapper) ((mapper) == 5)
#define CHR_HAS_FRAME_8K(mapper) ((mapper) == 30 || (mapper) == 28)

/* A single graphics owner serializes CHR writes. PRG-only interrupt hooks
   may interrupt it. Set global CHR topology with rendering off, and avoid
   overlapping CHR operations from mainline and interrupt contexts. */
bool __fastcall__ chr_map_8k(uint16 bank);
bool __fastcall__ chr_map_4k(uint8 slot, uint16 bank);
bool __fastcall__ chr_map_2k(uint8 slot, uint16 bank);
bool __fastcall__ chr_map_1k(uint8 slot, uint16 bank);
uint8 chr_get_8k(void);

/* MMC2/MMC4: 0=low FD, 1=low FE, 2=high FD, 3=high FE. */
bool __fastcall__ chr_map_4k_latch(uint8 slot, uint16 bank);

/* MMC5 set A (shared in 8x8 sprite mode, sprites in 8x16 mode).
   Background set B is independent only in normal 8x16 rendering. */
bool __fastcall__ chr_map_sprite_8k(uint16 bank);
bool __fastcall__ chr_map_sprite_4k(uint8 slot, uint16 bank);
bool __fastcall__ chr_map_sprite_2k(uint8 slot, uint16 bank);
bool __fastcall__ chr_map_sprite_1k(uint8 slot, uint16 bank);
bool __fastcall__ chr_map_bg_8k(uint16 bank);
bool __fastcall__ chr_map_bg_4k(uint8 slot, uint16 bank);
bool __fastcall__ chr_map_bg_2k(uint8 slot, uint16 bank);
bool __fastcall__ chr_map_bg_1k(uint8 slot, uint16 bank);

/* MMC5 global topology; configure while rendering is off. */
#define CHR_MODE_8K 0
#define CHR_MODE_4K 1
#define CHR_MODE_2K 2
#define CHR_MODE_1K 3
bool __fastcall__ mmc5_chr_mode(uint8 mode);

/* Mapper 30/A53 persistent frame bank existing NMI_MAP selection. */
bool __fastcall__ chr_frame_8k(uint16 bank);

#endif

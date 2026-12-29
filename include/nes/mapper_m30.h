#ifndef NES_MAPPER_M30_H
#define NES_MAPPER_M30_H
#include <nes/sys.h>

#define M30_SCREEN_LOW  0
#define M30_SCREEN_HIGH 1
#define M30_SECTOR_SIZE 0x1000

/* CHR-RAM bank select, 0-3; drives the same register field as bank_chr. */
void __fastcall__ m30_chr(uint8 bank);
/* One-screen page select (register bit 7); a no-op on boards that are not one-screen. */
void __fastcall__ m30_screen(uint8 page);
/* CHR bank the NMI maps at the top of each frame, for status-bar splits. */
void __fastcall__ m30_chr_split(uint8 bank);
/* SST39SF0x0 product id, 0 when the chip is not writable. */
uint8 __fastcall__ m30_flash_id(void);
/* Destructive calls require a known writable board and reserved storage.
   They return false before issuing commands for banks outside 0..30,
   destinations outside $8000..$BFFF, writes crossing a 4 KB sector,
   or writes to any byte that is not erased ($FF). */
/* Erase the 4 KB sector holding addr, a CPU address in the $8000-$BFFF window of PRG bank `bank`. */
bool __fastcall__ m30_flash_erase(uint8 bank, uint16 addr);
/* Program len bytes into an erased sector; src must sit in RAM or the fixed region. */
bool __fastcall__ m30_flash_write(uint8 bank, uint16 addr, const void *src, uint16 len);

#endif

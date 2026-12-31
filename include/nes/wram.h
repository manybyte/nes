#ifndef NES_WRAM_H
#define NES_WRAM_H
#include <nes/sys.h>

#define WRAM_NONE     0
#define WRAM_VOLATILE 1
#define WRAM_BATTERY  2
#define WRAM_SIZE     0x2000

/* Generic access never changes the header battery setting. Mapper 30
   flash is separate. Banks are 8 KiB each, mapped at $6000. */
uint8 __fastcall__ wram_kind(void);
uint8 __fastcall__ wram_banks(void);
bool __fastcall__ wram_enable(uint8 bank);
bool __fastcall__ wram_disable(void);

/* Mainline only. Require nonempty in-bank ranges and buffers in $0200..$07FF
   (write source may also be PRG ROM). Successful copies disable WRAM on boards with protection.
   MMC4 has permanently mapped WRAM.
   False rejects before any mapping or mutation. */
bool __fastcall__ wram_read(uint8 bank, uint16 offset, void *dst, uint16 len);
bool __fastcall__ wram_write(uint8 bank, uint16 offset, const void *src, uint16 len);

#endif

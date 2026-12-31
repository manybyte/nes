#ifndef NES_PAD_H
#define NES_PAD_H
#include <nes/sys.h>

#define PAD_PORT1 (*(volatile uint8 *)0x4016)
#define PAD_PORT2 (*(volatile uint8 *)0x4017)

#define PAD_A      0x80
#define PAD_B      0x40
#define PAD_SELECT 0x20
#define PAD_START  0x10
#define PAD_UP     0x08
#define PAD_DOWN   0x04
#define PAD_LEFT   0x02
#define PAD_RIGHT  0x01

uint8 __fastcall__ pad_poll(uint8 port);
uint8 __fastcall__ pad_held(uint8 port);
uint8 __fastcall__ pad_pressed(uint8 port);
uint8 __fastcall__ pad_released(uint8 port);

/* Ports are 0 and 1. Require two consecutive matching samples in at
   most max_reads. Failure leaves held/pressed/released unchanged. */
bool __fastcall__ pad_poll_bounded(uint8 port, uint8 max_reads);
/* Four Score snapshot, players 1..4. Invalid signatures leave output
   unchanged. Zapper returns normalized active-high light and trigger. */
bool __fastcall__ pad_four_score(uint8 *players);
#define PAD_ZAPPER_LIGHT   0x08
#define PAD_ZAPPER_TRIGGER 0x10
uint8 __fastcall__ pad_zapper(uint8 port);

#endif

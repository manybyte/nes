# CHR bank management

Include `nes/chr.h` for checked C calls or `nes/chr.inc` for assembly.
The mapper archive supplies the legal operations. An unsupported
operation fails to link. The `CHR_HAS_*` macros support preprocessor
selection with the game's chosen mapper number.

```c
#include <nes/chr.h>

if (chr_map_8k(1)) { /* selected a complete page */ }
if (chr_map_4k(1, 3)) { /* bank 3 at $1000 */ }

/* MMC5 normal 8x16 sprite rendering, mode changed during setup. */
mmc5_chr_mode(CHR_MODE_1K);
chr_map_sprite_1k(0, 258);
chr_map_bg_1k(0, 259);
```

A bank number is in units of the requested size. Slot zero starts at
PPU $0000, and slot n starts at n times that size. Checked calls return
true when applied and false for an invalid slot, bank, or current
topology. Invalid requests preserve the mapping. The window entries
use A/X = bank low/high and Y = slot in assembly, and return A = 0/1,
X = 0. C uses the cc65 fastcall convention with one slot byte on the
software stack. Whole-page calls use only A/X.

```asm
.include "nes/chr.inc"
chr_map 8, $0000, 1            ; Mapper 30: exact legacy whole-bank call
chr_map 2, $1000, 3            ; MMC3/MMC5: native-size bank 3
chr_latch 0, 2                 ; MMC2/MMC4: low FD latch bank 2
chr_mode CHR_MODE_1K           ; MMC5 setup
chr_map 1, $0000, 258, CHR_ROLE_SPRITE
chr_frame 1                    ; Mapper 30/A53 frame bank
```

Constant assembly requests validate mapper, size, address/alignment,
role and bank against the configured linker capacity. Macro operands
accept ordinary constant expressions, including bank, window and mode
arithmetic. Whole and frame
constants use the native selector directly. Smaller constants call a
prevalidated entry and retain runtime inversion, mode and role checks.
The internal `*_known` and `chr__frame_native` labels require the same
static validation when called outside the macro.

## Windows and profile limits

Capacity is the smaller of configured CHR ROM or CHR RAM (NES 2.0
shift) and the hardware bank field/wiring. The existing ROM profiles
and optional segment names stay valid. MMC1 and MMC3 now also accept
optional `CHR0`…`CHR15` (MMC1) or `CHR0`…`CHR31` (MMC3) 8 KiB segments for larger
ROMs. Use either those bank segments or the existing `CHARS` segment
for the same storage.

| Mapper | Supported checked windows | Selectable capacity |
|---|---|---|
| NROM, UxROM, AxROM | Fixed 8 KiB bank 0 | 8 KiB (bank 0 succeeds as a no-op) |
| CNROM | 8 KiB | 32 KiB ROM (four banks) |
| A53 | 8 KiB, frame 8 KiB | Up to 32 KiB RAM |
| Mapper 30 | 8 KiB, frame 8 KiB | 32 KiB RAM, 24 KiB in four-screen (bank 3 reserved) |
| MMC1 | 4 KiB in current 4 KiB mode, 8 KiB in either CHR mode | Up to 128 KiB ROM; supplied CHR-RAM/512 KiB PRG wiring uses only the two 4 KiB RAM pages |
| MMC2, MMC4 | 4 KiB latch pair or individual FD/FE register, 8 KiB | Up to 128 KiB ROM |
| MMC3 | 1 KiB in native 1 KiB half, 2/4/8 KiB contiguous | Up to 256 KiB ROM/RAM address field, configured capacity limits it |
| MMC5 | 1/2/4/8 KiB in selected global mode, separate set A/B roles | Existing profiles require CHR ROM, 8 KiB–1 MiB |

MMC1 retains its PRG-half and WRAM bits through the existing serial
register helpers. The 512 KiB PRG variant requires its CHR-RAM board
wiring and the existing fixed-bank finalizer. MMC3 uses the native
1/2 KiB registers. On the 1 KiB half a 2 KiB request writes two
contiguous pages, while 4 KiB writes either two 2 KiB or four 1 KiB
registers. Inversion changes which half supports 1 KiB. The checked
operation resolves the PPU window using current inversion.

MMC2/MMC4 pairs map both latch alternatives to the same 4 KiB bank.
`chr_map_4k_latch` and `chr_latch` select an individual alternative
(0=low FD, 1=low FE, 2=high FD, 3=high FE).

On MMC5, `mmc5_chr_mode` changes the interpretation of every CHR
register. Select the mode first and use matching window sizes. Set A
is the ordinary shared map in 8x8 sprite mode and the sprite map in
8x16 sprite mode. Explicit sprite and background role calls require the
8x16 setting in the libnes PPUCTRL shadow. Set B's 1/2/4 KiB slots
repeat across both 4 KiB pattern table addresses. An 8 KiB mode has one
slot in either set. A 16-bit bank supports the upper bits of large
CHR ROMs, written to $5130 before the selected bank register. PPUDATA
reads use the last selected register set in 8x16 mode. Extended
attributes and vertical split have separate raw hardware policies
and bypass normal background register mapping. Existing `bank_chr`
and checked whole 8 KiB selection reset mode 0 and both register sets.

## Ownership and shadow consistency

Use a single graphics writer. Configure global mode/inversion while
rendering is off or deliberately serialize the change with graphics
publication. With a frame CHR owner, disable its interrupt access while
preloading CHR RAM. PRG/data-only NMI and IRQ hooks may interrupt a
checked window operation. Simultaneous competing CHR writes must be
serialized by the game, especially MMC5 upper-bit/register pairs and
MMC3 grouped native-register writes. The checked calls do not scan or
cache every CHR register to synchronize conflicting graphics writers.
Raw register access retains its existing shadow invalidation contract.

`chr_get_8k` returns the known contiguous whole bank, or
`CHR_BANK_UNKNOWN` ($FF) following a split mapping. It derives the
result from the MMC1/MMC3 native shadows. MMC3's whole-bank getter
ignores the hardware-ignored low bit of R0/R1; native register getters
still return the raw shadow. Their existing
`bank_chr_get` remains the legacy anchor-bank getter. On MMC2/MMC4/MMC5,
partial operations invalidate the existing whole-bank marker, and a
later whole-bank operation establishes a known bank again. MMC5 adds
one optional byte for its explicit CHR mode; the rest use existing
native state.

Mapper 30 and A53 frame selection uses the existing `NMI_MAP` owner.
The checked dynamic form is `chr_frame_8k`; the constant macro
validates and stores the frame bank directly. Combine it with Cube's
existing `_cube_chr_commit`, which runs only at initialization and a
completed camera commit. The NMI publication also marks the bank that
actually committed, distinct from a newer pending split request. If
NMI interrupts an IRQ, the optional frame-owner IRQ fragments reconcile
a stale CHR restore before IRQ returns, preserving the committed
mapping. A temporary IRQ change still restores the saved bank when
no NMI published a frame. These fragments and their single commit
byte are absent from ordinary bank-only builds. Custom Mapper 30/A53
linker configurations that use the frame owner must include the
optional fall-through segments `IRQ_FRAME_SAVE` immediately before
`IRQ_SAVE`, and `IRQ_FRAME_RESTORE` immediately after `IRQ_RESTORE`,
both with `remove_dead = no` in fixed ROM. No additional scheduler or
asset cache is needed.

## Measured linked costs

Run `make check-chr NES_LIB=../retro65/lib/nes.lib`. The benchmark
links individual operations and measures the full call, including
argument setup and return. Native references assume valid topology
and capacity. MMC5 native comparisons write upper and selected
registers under the same single-writer contract. Mode 0 partial calls
also publish the whole-bank marker and mode. The smaller explicit modes
already established those shadows at setup, so window writes reuse them. Constant code checks static facts at link time.
Dynamic ASM checks runtime bounds, and C also passes its slot through
the software stack. All repeated same-bank calls measured the same
cycle count as the first call. C slot calls cost 65 cycles more than
direct checked ASM in the non-boundary case, with a further 10 cycles
when the software stack crosses a page.

Cells list native / constant ASM / dynamic ASM / C in that order.
C boundary peak cycles are in parentheses. Linked ROM includes DATA,
startup and common benchmark harness, excluding CHR data and physical
padding. ZP/BSS is total linked use (the harness includes one result byte).
Hardware stack is additional depth during the call. Software stack is
the C call's additional allocation in bytes.

| Operation | Cycles | Callsite bytes | Linked ROM bytes | ZP/BSS | Hardware stack | Software stack |
|---|---:|---:|---:|---:|---:|---:|
| nrom whole8 | 14/14/40/40 | 5/5/7/7 | 307/307/329/329 | 13/1 | 2/2/4/4 | 0 |
| m30 whole8 | 78/78/104/104 | 5/5/7/7 | 667/667/689/689 | 16/1 | 2/2/4/4 | 0 |
| a53 whole8 | 87/87/113/113 | 5/5/7/7 | 553/553/575/575 | 15/4 | 4/4/6/6 | 0 |
| mmc1 whole8 | 171/171/197/197 | 5/5/7/7 | 1090/1090/1112/1112 | 19/1 | 4/4/6/6 | 0 |
| mmc3 whole8 | 370/370/396/396 | 5/5/7/7 | 465/465/487/487 | 16/9 | 6/6/8/8 | 0 |
| mmc2 whole8 | 54/54/80/80 | 5/5/7/7 | 361/361/383/383 | 13/3 | 2/2/4/4 | 0 |
| mmc5 whole8 | 50/50/76/76 | 5/5/7/7 | 412/412/434/434 | 14/3 | 2/2/4/4 | 0 |
| m30 frame8 | 25/18/44/44 | 5/5/7/7 | 713/713/735/735 | 16/3 | 2/2/4/4 | 0 |
| a53 frame8 | 20/18/44/44 | 5/5/7/7 | 635/635/657/657 | 15/6 | 2/2/4/4 | 0 |
| mmc1 low4 | 86/124/136/201 (211) | 5/9/9/12 | 1082/1154/1154/1179 | 19/1 | 2/4/4/5 | 1 |
| mmc2 pair4 | 16/43/55/120 (130) | 13/9/9/12 | 337/396/396/421 | 13/3 | 0/2/2/5 | 1 |
| mmc2 latch4 | 12/43/55/120 (130) | 10/9/9/12 | 334/410/410/435 | 13/3 | 0/2/2/5 | 1 |
| mmc4 pair4 | 16/43/55/120 (130) | 13/9/9/12 | 337/396/396/421 | 13/3 | 0/2/2/5 | 1 |
| mmc4 latch4 | 12/43/55/120 (130) | 10/9/9/12 | 334/410/410/435 | 13/3 | 0/2/2/5 | 1 |
| mmc3 single1 | 48/92/106/171 (181) | 7/9/9/12 | 464/517/517/542 | 16/9 | 3/5/5/5 | 1 |
| mmc3 native2 | 48/90/102/167 (177) | 7/9/9/12 | 464/533/533/558 | 16/9 | 3/5/5/5 | 1 |
| mmc3 paired2 | 96/147/159/224 (234) | 14/9/9/12 | 471/533/533/558 | 16/9 | 3/5/5/5 | 1 |
| mmc3 paired4 | 96/142/154/219 (229) | 14/9/9/12 | 471/543/543/568 | 16/9 | 3/5/5/5 | 1 |
| mmc3 group4 | 192/271/283/348 (358) | 28/9/9/12 | 485/543/543/568 | 16/9 | 3/5/5/5 | 1 |
| mmc5 sprite_1k | 12/67/76/141 (151) | 10/9/9/12 | 420/493/493/518 | 14/4 | 0/3/3/5 | 1 |
| mmc5 bg_1k | 12/67/76/141 (151) | 10/9/9/12 | 420/493/493/518 | 14/4 | 0/3/3/5 | 1 |
| mmc5 sprite_2k | 12/69/78/143 (153) | 10/9/9/12 | 420/494/494/519 | 14/4 | 0/3/3/5 | 1 |
| mmc5 bg_2k | 12/69/78/143 (153) | 10/9/9/12 | 420/494/494/519 | 14/4 | 0/3/3/5 | 1 |
| mmc5 sprite_4k | 12/71/80/145 (155) | 10/9/9/12 | 420/495/495/520 | 14/4 | 0/3/3/5 | 1 |
| mmc5 bg_4k | 12/71/80/145 (155) | 10/9/9/12 | 420/495/495/520 | 14/4 | 0/3/3/5 | 1 |
| mmc5 sprite_8k | 24/73/81/81 | 20/7/7/7 | 430/475/475/475 | 14/4 | 0/3/3/3 | 0 |
| mmc5 bg_8k | 24/73/81/81 | 20/7/7/7 | 430/475/475/475 | 14/4 | 0/3/3/3 | 0 |
| MMC5 mode | 16/36/36/36 | 13/5/5/5 | 390/406/406/406 | 14/4 | 0/2/2/2 | 0 |

The optional interface without any calls links identical segments across
all 18 supplied layouts. Constant whole 8 KiB calls reproduce the same
5-byte sequence and cycles as the existing native selector. Constant
frame selection avoids repeating the native range/mirroring guard.
The IRQ publication repair costs 29 linked bytes on Mapper 30 and 90
on A53 in these frame-only fixtures, with one byte of BSS each and no
extra zero-page or frame-selector call cost. A53's isolated frame
fixture now also links the existing coherent CHR setter used for its
IRQ repair. Ordinary whole-bank fixtures retain the same linked size,
RAM and call cycles. Each owner marks the committed frame in six NMI
cycles; Mapper 30 also saves five NMI restore cycles by reusing the
already-packed PRG/CHR value.

MMC5 sprite-only 1/2/4 KiB size-specific entries save 27 linked ROM bytes
and 10 cycles each versus delegating through the shared-role entry.
This also avoids pulling the shared-role mapper into games using
independent sprite and background registers. A mixed same-size shared
and sprite fixture uses 558/560/562 linked ROM bytes, compared with
529/530/531 for the old wrappers, retaining the 10-cycle gain. Direct
role code uses the existing native window macro for both roles.

The CHR ROM tests cover every supplied linker profile and additional
Mapper 30 mirroring, MMC1 ROM/RAM, MMC3 256 KiB ROM and MMC5 up to 1 MiB.
The 1 KiB page sentinels distinguish physical bank indices including
MMC3 page 255 and MMC5 page 1023. MMC5 also renders distinct sprite
and background colors using the independent role registers. MMC1/3
CHR-RAM profiles validate capacity and native shadows. Studio's current
RAM mapping for these mappers does not model arbitrary remapped RAM
pages, so the physical rearrangement tests use CHR ROM. Mapper 30/A53
RAM banks use physical write/read tests. The MMC5 CHR-RAM link is
rejected by its existing board configuration assertion.

The interrupt ROMs force PRG-only IRQ, ready NMI and lag NMI during
MMC3 selector and composed-register writes and between MMC5 upper
and lower writes. Mapper 30/A53 frame-owner ROMs force ready and lag
NMIs before/after IRQ save, during normal IRQ restore, and again during
the repair itself, checking the physical CHR page and pending versus
committed choice. Separate non-frame ROMs verify legacy IRQ restore.
The existing 54 forced-bank interleavings and 18
assembly/C far-call profiles also run. Physical hardware and
simultaneous competing CHR writers are outside this tested contract.

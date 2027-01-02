# Program and data banking

Include `nes/bank.h` to select PRG banks with `bank_prg` and data banks with `bank_data`. MMC3 and MMC5 have an independent data window at $A000. Other banked layouts share the code mapping. Code doing the selection must remain mapped. For temporary data access, guard the entire scope with a matching push and pop.

```c
if (bank_can_push(data_bank)) {
    bank_push(data_bank);
    /* Read the mapped data. */
    bank_pop();
}
```

Switchable bank units and fixed regions depend on the board. MMC2 keeps $A000–$FFFF fixed; common 16 KiB banking layouts keep $C000–$FFFF fixed. AxROM switches the whole CPU ROM window.

## Far calls

Assembly games can use `nes/bank.inc` to call another program bank by label.

```asm
.import EnemyTick
farjsr EnemyTick
```

The linker supplies the bank and the trampoline restores the caller's mapping. Use `farjsr bank, label` for an explicit selection. A normal JSR is appropriate for a fixed routine. `farjmp` is a tail call whose existing return frame must remain reachable in the destination mapping.

In C, declare the routine between the wrapped-call pragmas, with the bank number of its PRG segment (2 in this example).

```c
#pragma wrapped-call (push, bank_far, 2)
void enemy_tick(void);
#pragma wrapped-call (pop)

enemy_tick();
```

For a dynamic call, use `bank_call(bank, fn)`. Keep the mapper's bank units and fixed windows in mind. AxROM switches the entire CPU ROM window and requires its replicated trampoline.

## Query and configure the board

Use `bank_prg_get()`, `bank_data_get()` and `bank_mirror_get()` to read mapper selections. Use `bank_mirror(mode)` with a supported `BANK_MIRROR_*` value. The numbered runtime mirroring modes are distinct from the linker header's `NES_MIRRORING` setting.

Include `nes/board.h` for the linked board descriptor, including mapper, memory geometry and flags such as `BOARD_IRQ` and `BOARD_DATA_WINDOW`. Select pattern memory with the [CHR API](chr-banking.md). Board-specific headers under `nes/mapper_*.h` expose any extra hardware controls.

[API index](api.md)

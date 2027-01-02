# Random numbers

Include `nes/rand.h` in C or `nes/rand.inc` in assembly.

- `rand_seed(seed)` initializes the generator with a 16-bit seed.
- `rand_u8()` returns an eight-bit pseudorandom value.
- `rand_u16()` returns a sixteen-bit pseudorandom value.

For example, seed from a frame counter sampled when the player starts the game.

```c
#include <nes/rand.h>
#include <nes/nmi.h>

rand_seed(nmi_frames());
direction = rand_u8() & 3;
```

Use a fixed seed for reproducible gameplay or tests.

[API index](api.md)

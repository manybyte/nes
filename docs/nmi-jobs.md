# NMI jobs

Use the existing [VRAM buffer](graphics.md) for ordinary writes and fills. Its direct byte runs already prepare most PPU work efficiently. For a game-specific hardware operation, use an optional four-entry NMI job queue. Each entry contains a registered handler ID and a copied 16-bit argument.

## Register and enqueue

Register a static table of small assembly handlers in exactly one game source. IDs follow table order, starting at zero. Each handler receives the argument low byte in A and high byte in Y and returns with RTS. Declare an upper bound on its execution time, including all branches, nested calls and its final RTS. A handler may declare at most 256 CPU cycles.

```asm
.include "nes/nmi_jobs.inc"

nmi_jobs_begin
    nmi_job DrawIndicator, 48
nmi_jobs_end

.segment "CODE"
.proc DrawIndicator
    ; The upper byte is unused in this example. This indicator lives
    ; in a game-owned portion of the nametable.
    pha
    lda #$23
    sta $2006
    lda #$80
    sta $2006
    pla
    sta $2007
    rts
.endproc
```

```c
#include <nes/nmi_jobs.h>

if (nmi_job_try_enqueue(0, indicator_tile)) {
    /* Accepted. The handler owns this argument value. */
}
```

For assembly enqueue, use `jsr nmi_job_try_enqueue` with A/X = argument low/high and Y = handler ID. A returns 1 on acceptance, zero on rejection. C uses the ordinary cc65 fastcall interface. Invalid IDs and full queues are rejected before any stored entry changes. `nmi_job_pending()` reports the number of outstanding entries (`jsr _nmi_job_pending` in assembly). Call these routines from the main thread with libnes code mapped (bank 0 on AxROM). Treat accepted work as complete when the queue drains or the handler records its completion in game-owned state. The queue copies the two-byte argument; if it represents a pointer, keep the referenced data stable and mapped through completion.

## Frame timing and ownership

A ready frame with an eligible job executes one entry after OAM DMA and all `NMI_RESERVE` predicates. A job uses the generic graphics window for itself, deferring VBUF and palette publication. The next eligible frame gives those uploads their ordinary slot, even when more jobs remain. Reserved strip frames and lag frames preserve the entire queue. Keep calling `nmi_wait()` after complete game preparation. With Cube, finish outstanding scrolling work before choosing a free frame for an urgent job.

Handlers run in interrupt context. Put their code, nested calls and ROM arguments in permanently mapped PRG (AxROM uses bank 0 during NMI). The registration macro checks the declared cycle bound and the handler's linked PRG address. It cannot verify arbitrary instruction paths. Use measured or statically bounded assembly routines, preserve interrupted program scratch and the cc65 software stack, and return with the hardware stack balanced. A, X, Y and flags are scratch. Keep NMI enabled and PRG mapping unchanged. Let the runtime restore normal PPU state. The job stage has no more than 120 CPU cycles of overhead in addition to the selected handler. Reserve this time along with DMA, mapper, audio and application work. On a generic frame, the byte capacity of VBUF does not establish the available time: budget the upload, palette and all other NMI work together.

A job that changes CHR banks must use the mapper's persistent frame owner, where supported. Coordinate any later Cube CHR or background animation publication through that same owner. Deferred VRAM writes execute against the mapping active at upload time; keep a queued physical CHR target pinned until its data has published. Keep custom nametable writes out of Cube's resident map and custom palette writes coordinated with the palette API.

The queue links only when used. Custom linker configurations must provide the optional read-only `NMI_JOB` segment between `NMI_RESERVE` and `NMI_VBUF`, in the same NMI-visible ROM region as those stages.

[API index](api.md)

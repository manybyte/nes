.ifndef NES_BANK_INC
NES_BANK_INC = 1

.include "nes/sys.inc"

BANK_MIRROR_V    = 0
BANK_MIRROR_H    = 1
BANK_MIRROR_LOW  = 2
BANK_MIRROR_HIGH = 3
BANK_MIRROR_FOUR = 4
BANK_STACK_DEPTH = 8

.global _bank_prg
.global _bank_prg_get
.global _bank_data
.global _bank_data_get
; Mainline data scopes only. Guard push and matching pop with _bank_can_push.
.global _bank_can_push
.global _bank_push
.global _bank_pop
.global _bank_chr
.global _bank_chr_get
.global _bank_mirror
.global _bank_mirror_get
.global _bank_call
.global _bank_far
.global bank__farjmp
.globalzp bank__reg
.globalzp _bank_shadow
.importzp ptr4, tmp4

; Mapper PRG setters preserve ptr4: the trampoline uses it for the
; destination before entry and for A/X results during restoration.
.macro bank__far pbank, plabel
    pha
    lda #<(plabel)
    sta ptr4
    lda #>(plabel)
    sta ptr4+1
    lda #<(pbank)
    sta tmp4
    pla
.endmacro

; The linker owns the bank and run address. The native bank unit is 8 KiB
; on MMC2/3/5, 32 KiB on AxROM, and 16 KiB on the other supported boards.
; NES_PRG_BANKS counts 16 KiB units. The supplied fixed region may span
; multiple native banks while retaining the bank attribute of its start.
.macro bank__auto target, entry, instruction
    .local @banked, @bank_count, @eight_k, @fixed_start, @fixed_bank
    .import NES_MAPPER, NES_PRG_BANKS
    @eight_k = NES_MAPPER = 4 || NES_MAPPER = 5 || NES_MAPPER = 9
    @bank_count = NES_PRG_BANKS * (1 + @eight_k) / (1 + (NES_MAPPER = 7))
    @fixed_start = $C000 - $2000 * (NES_MAPPER = 9)
    @fixed_bank = @bank_count - 1 - (NES_MAPPER = 4 || NES_MAPPER = 5) - 2 * (NES_MAPPER = 9)
    @banked = NES_MAPPER <> 0 && NES_MAPPER <> 3 && (NES_MAPPER = 7 || target < @fixed_start)
    .assert NES_MAPPER = 0 || NES_MAPPER = 1 || NES_MAPPER = 2 || NES_MAPPER = 3 || NES_MAPPER = 4 || NES_MAPPER = 5 || NES_MAPPER = 7 || NES_MAPPER = 9 || NES_MAPPER = 10 || NES_MAPPER = 28 || NES_MAPPER = 30, lderror, "automatic far call: unsupported mapper"
    .assert target >= $8000 && target <= $FFFF, lderror, "automatic far call: target is not in PRG ROM"
    .assert .bank(target) >= 0 && .bank(target) < @bank_count && .bank(target) <= 255, lderror, "automatic far call: invalid target bank"
    .assert (NES_MAPPER <> 4 && NES_MAPPER <> 5) || target < $A000 || target >= $C000, lderror, "automatic far call: target is in the independent PRG data window"
    .assert @banked || NES_MAPPER = 0 || NES_MAPPER = 3 || (.bank(target) >= @fixed_bank && .bank(target) <= @fixed_bank + @eight_k * ((target - @fixed_start) / $2000)), lderror, "automatic far call: target is not linked to a fixed PRG bank"
    bank__far .bank(target), target
    ; A fixed destination already occupies its CPU window. Select the near
    ; operand at link time without adding any runtime branch or bank write.
    instruction target + @banked * (entry - target)
.endmacro

.macro farjsr pbank, plabel
    .ifblank plabel
        bank__auto pbank, _bank_far, jsr
    .else
        bank__far pbank, plabel
        jsr _bank_far
    .endif
.endmacro

; A tail transfer leaves the existing return address on the stack.
; It must remain mapped, or return through an enclosing far-call frame.
.macro farjmp pbank, plabel
    .ifblank plabel
        bank__auto pbank, bank__farjmp, jmp
    .else
        bank__far pbank, plabel
        jmp bank__farjmp
    .endif
.endmacro

.macro bank_prg_fixed pbank
    lda #pbank
    jsr _bank_prg               ; mapper protocol and clobbers of _bank_prg
.endmacro

.endif

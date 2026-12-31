#define NES_LIBRARY 1
#include <nes/wram.h>
#include <string.h>

static bool valid_range(uint16 offset, uint16 len)
{
    return len && offset < WRAM_SIZE && len <= WRAM_SIZE - offset;
}

static bool internal_ram(uint16 addr, uint16 len)
{
    return addr >= 0x0200 && addr < 0x0800 && len <= 0x0800 - addr;
}

bool __fastcall__ wram_read(uint8 bank, uint16 offset, void *dst, uint16 len)
{
    if (!valid_range(offset, len) || !internal_ram((uint16)dst, len) ||
        !wram_enable(bank)) return false;
    memcpy(dst, (const void *)(0x6000 + offset), len);
    return wram_disable();
}

bool __fastcall__ wram_write(uint8 bank, uint16 offset, const void *src, uint16 len)
{
    uint16 addr = (uint16)src;
    if (!valid_range(offset, len)) return false;
    if (!internal_ram(addr, len) && (addr < 0x8000 || addr > 0xffffu - (len - 1)))
        return false;
    if (!wram_enable(bank)) return false;
    memcpy((void *)(0x6000 + offset), src, len);
    return wram_disable();
}

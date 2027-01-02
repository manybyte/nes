const assert = require('node:assert/strict')
const fs = require('node:fs')
const {resolve, join} = require('node:path')
const {tmpdir} = require('node:os')
const [wasmDir, romPath, labelsPath, mode, expected] = process.argv.slice(2)

;(async () => {
    const dir = fs.mkdtempSync(join(tmpdir(), 'nes-chr-'))
    try {
        const glue = join(dir, 'nes.cjs')
        fs.copyFileSync(resolve(wasmDir, 'nes.js'), glue)
        const m = await require(glue)({locateFile: file => resolve(wasmDir, file)})
        m._init(); m._powerOn()
        const rom = fs.readFileSync(romPath)
        const ptr = m._malloc(rom.length)
        m.HEAPU8.set(rom, ptr)
        assert.equal(m._loadNESROM(ptr, rom.length), 0)
        m._free(ptr)
        const labels = Object.fromEntries(fs.readFileSync(labelsPath, 'utf8').split('\n')
            .filter(line => line.startsWith('al ')).map(line => {
                const [, address, name] = line.split(/\s+/)
                return [name.slice(1), parseInt(address, 16)]
            }))
        if (mode === 'bench' || mode === 'bench-boundary') {
            for (let i = 0; i < 500000 && m._getPC() !== labels.Begin; i++) m._stepInstruction()
            assert.equal(m._getPC(), labels.Begin, 'benchmark entry')
            const sp = m._getCPUSP()
            const csp = () => m._readByte(labels.c_sp) + 256 * m._readByte(labels.c_sp + 1)
            // Keep the measurement away from the software stack's page
            // boundary so its two-byte pointer updates are unambiguous.
            const initialCsp = csp() - (mode === 'bench' ? 8 : 0)
            m._writeByte(labels.c_sp, initialCsp & 255)
            m._writeByte(labels.c_sp + 1, initialCsp >> 8)
            let cycles = 0, stack = 0, software = 0
            while (m._getPC() !== labels.End) {
                cycles += m._stepInstruction()
                stack = Math.max(stack, sp - m._getCPUSP())
                software = Math.max(software, initialCsp - csp())
                assert.ok(cycles < 10000)
            }
            assert.equal(m._getCPUSP(), sp)
            assert.equal(csp(), initialCsp)
            if (expected) assert.equal(m._getCPUA(), 1, 'valid checked request')
            console.log(JSON.stringify({bytes: labels.End - labels.Begin, cycles, stack, software}))
        }
        for (let i = 0; i < 1500000 && !m._readByte(labels._result); i++) m._stepInstruction()
        assert.equal(m._readByte(labels._result), 0x50, 'CHR cartridge result')
        if (mode === 'mmc5') {
            const frame = m._getPPUFrame()
            while (m._getPPUFrame() < frame + 2) m._stepInstruction()
            const pixel = (x, y) => Array.from(m.HEAPU8.subarray(
                m._getFramebufferPtr() + (y * 256 + x) * 4,
                m._getFramebufferPtr() + (y * 256 + x) * 4 + 3))
            const bg = pixel(20, 42)
            const sprite = pixel(42, 42)
            assert.deepEqual(bg, [152, 34, 32], 'independent MMC5 background')
            assert.deepEqual(sprite, [56, 204, 108], 'independent MMC5 sprite')
            console.log(romPath + ': independent MMC5 rendered pixels', bg, sprite)
        }
        if (mode !== 'bench' && mode !== 'bench-boundary') console.log(romPath + ': CHR checks passed')
    } finally {
        fs.rmSync(dir, {recursive: true, force: true})
    }
})().catch(error => { console.error(error); process.exitCode = 1 })

// Run the real cartridge on Studio's NES core and check physical pixels
// as well as the DMA-published sprite list in each sprite-size/mask mode.
const assert = require('node:assert/strict')
const {readFileSync, copyFileSync, mkdtempSync, rmSync} = require('node:fs')
const {resolve, join} = require('node:path')
const {tmpdir} = require('node:os')
const [wasmDir, romPath, labelsPath] = process.argv.slice(2)
assert.ok(labelsPath, 'usage: test_oam_clip_studio.cjs <wasm-dir> <rom> <labels>')

;(async () => {
    const dir = mkdtempSync(join(tmpdir(),'libnes-oam-clip-'))
    try {
        const glue = join(dir,'nes.cjs')
        copyFileSync(resolve(wasmDir,'nes.js'),glue)
        const make = require(glue)
        const m = await make({locateFile:n=>resolve(wasmDir,n)})
        m._init()
        m._powerOn()
        const rom = readFileSync(romPath)
        const ptr = m._malloc(rom.length)
        m.HEAPU8.set(rom,ptr)
        assert.equal(m._loadNESROM(ptr,rom.length),0)
        m._free(ptr)
        const labels = Object.fromEntries(readFileSync(labelsPath,'utf8').split('\n')
            .filter(line=>line.startsWith('al ')).map(line=>{
                const [,a,n]=line.split(/\s+/)
                return [n.slice(1),parseInt(a,16)]
            }))
        const verified = new Set()
        let previous=0, stable=0
        for(let frame=0;frame<100 && verified.size<4;frame++){
            assert.ok(m._tickFrame(40000)>0)
            const result=m._readByte(labels._result)
            assert.ok(result===0 || result===0x50,'cartridge check $'+result.toString(16))
            const phase=m._readByte(labels._phase)
            stable=phase===previous?stable+1:0
            previous=phase
            if(!phase || stable!==2 || verified.has(phase))continue
            assert.equal(result,0x50)
            const tall=!(phase&1), masked=phase>2, height=tall?16:8
            const expected=masked?[[0,2,0,7],[0,2,0,8]]:[[0,2,0,0]]
            expected.push([29,2,0,254],[237,2,0,100])
            const oam=Array.from({length:256},(_,i)=>m._getPPUOAMByte(i))
            assert.deepEqual(oam.slice(0,4*expected.length),expected.flat(),'visible OAM')
            for(let slot=expected.length;slot<64;slot++)assert.equal(oam[4*slot],255,'hidden OAM')
            const framebuffer=m.HEAPU8.subarray(m._getFramebufferPtr(),m._getFramebufferPtr()+256*240*4)
            for(let y=0;y<240;y++)for(let x=0;x<256;x++){
                const sprite=expected.some(([oy,,,sx])=>x>=sx&&x<sx+8&&y>oy&&y<=oy+height)
                const visible=sprite&&(!masked||x>=8), i=(y*256+x)*4
                // CHR tiles use solid palette entry $30; backdrop is $0f.
                assert.equal(framebuffer[i],visible?236:0,'phase '+phase+' at '+x+','+y)
                assert.equal(framebuffer[i+1],visible?238:0)
                assert.equal(framebuffer[i+2],visible?236:0)
            }
            verified.add(phase)
        }
        assert.equal(verified.size,4)
        console.log('PASS cartridge logic, DMA OAM, 8x8/8x16 full and left-masked pixels (245760)')
    } finally {
        rmSync(dir,{recursive:true,force:true})
    }
})().catch(error=>{console.error(error);process.exitCode=1})

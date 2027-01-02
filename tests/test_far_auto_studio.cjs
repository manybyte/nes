// Run real nested far calls, tail calls and an interrupt on linked mapper ROMs.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const {resolve,join} = require('node:path')
const {tmpdir} = require('node:os')
const [wasmDir,romPath,labelsPath,mode] = process.argv.slice(2)
;(async () => {
    const dir=fs.mkdtempSync(join(tmpdir(),'nes-far-auto-'))
    try {
        const glue=join(dir,'nes.cjs')
        fs.copyFileSync(resolve(wasmDir,'nes.js'),glue)
        const m=await require(glue)({locateFile:n=>resolve(wasmDir,n)})
        m._init(); m._powerOn()
        const rom=fs.readFileSync(romPath), ptr=m._malloc(rom.length)
        m.HEAPU8.set(rom,ptr)
        assert.equal(m._loadNESROM(ptr,rom.length),0)
        m._free(ptr)
        const labels=Object.fromEntries(fs.readFileSync(labelsPath,'utf8').split('\n')
            .filter(l=>l.startsWith('al ')).map(l=>{const [,a,n]=l.split(/\s+/);return[n.slice(1),parseInt(a,16)]}))
        const read=name=>m._readByte(labels[name])
        function finish(){
            for(let i=0;i<500000 && !read('_result');i++) m._stepInstruction()
            assert.equal(read('_result'),0x50,'cartridge test result $'+read('_result').toString(16))
        }
        if(mode==='c' || mode==='interleave'){
            finish()
            console.log(romPath + (mode==='c' ? ': C wrapped calls and bank_call passed' : ': forced IRQ and ready/lag NMI interleavings passed'))
            return
        }
        function until(name){
            for(let i=0;i<500000;i++){
                if(m._getPC()===labels[name])return
                assert.equal(read('_result'),0,'cartridge check before '+name)
                m._stepInstruction()
            }
            throw Error('timeout '+name+' PC '+m._getPC())
        }
        function measure(prefix){
            until(prefix+'Begin')
            const sp=m._getCPUSP(), start=labels[prefix+'Begin'], end=labels[prefix+'End']
            const code=Array.from({length:end-start},(_,i)=>m._readByte(start+i))
            let cycles=0, stack=0
            while(m._getPC()!==end){
                cycles+=m._stepInstruction()
                stack=Math.max(stack,sp-m._getCPUSP())
                assert.ok(cycles<10000)
            }
            assert.equal(m._getCPUSP(),sp)
            return {bytes:end-start,cycles,stack,code}
        }
        const auto=measure('Auto'), explicit=measure('Explicit')
        const cross = labels.CrossAutoBegin !== undefined
            ? {auto:measure('CrossAuto'), explicit:measure('CrossExplicit')} : null
        if(cross) assert.deepEqual(cross.auto,cross.explicit,'cross-half call code/cost')
        const fixed=measure('Fixed')
        assert.equal(auto.bytes,17)
        assert.equal(explicit.bytes,17)
        assert.equal(fixed.bytes,17)
        if(mode!=='flat'){
            assert.deepEqual(auto,explicit,'switched automatic and explicit code/cost')
        }
        assert.equal(fixed.code[14],0x20)
        assert.equal(fixed.code[15]+256*fixed.code[16],mode==='axrom' ? labels._bank_far : labels.FixedTarget)
        finish()
        for(const p of [auto,explicit,fixed,...(cross ? Object.values(cross) : [])])delete p.code
        console.log(JSON.stringify({rom:romPath,auto,explicit,fixed,...(cross ? {cross} : {})}))
    } finally {fs.rmSync(dir,{recursive:true,force:true})}
})().catch(e=>{console.error(e);process.exitCode=1})

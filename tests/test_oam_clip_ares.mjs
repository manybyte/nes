import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {resolve} from 'node:path'
import {pathToFileURL,fileURLToPath} from 'node:url'

const [corePath,romPath,labelsPath]=process.argv.slice(2)
assert.ok(labelsPath,'usage: test_oam_clip_ares.mjs <ares-fc.mjs> <rom> <labels>')
const core=pathToFileURL(resolve(corePath))
const {default:create}=await import(core)
const m=await create({locateFile:p=>fileURLToPath(new URL(p,core))})
const rom=readFileSync(romPath), ptr=m._ares_fc_alloc(rom.length)
m.HEAPU8.set(rom,ptr)
assert.ok(m._ares_fc_load(ptr,rom.length),m.UTF8ToString(m._ares_fc_error()))
m._ares_fc_free(ptr)
const labels=Object.fromEntries(readFileSync(labelsPath,'utf8').split('\n')
    .filter(line=>line.startsWith('al ')).map(line=>{
        const [,a,n]=line.split(/\s+/)
        return [n.slice(1),parseInt(a,16)]
    }))
const nodes=Object.fromEntries(Array.from({length:m._ares_fc_debug_node_count()},(_,i)=>
    [m.UTF8ToString(m._ares_fc_debug_node_name(i)),i]))
const read=(name,size)=>{
    const ptr=m._ares_fc_debug_memory_read(nodes[name],0,size)
    return m.HEAPU8.slice(ptr,ptr+size)
}
const verified=new Set()
let previous=0, stable=0
for(let frame=0;frame<100&&verified.size<4;frame++){
    m._ares_fc_run_frame()
    const ram=read('CPU RAM',0x800), result=ram[labels._result], phase=ram[labels._phase]
    assert.ok(result===0||result===0x50,'cartridge check $'+result.toString(16))
    stable=phase===previous?stable+1:0
    previous=phase
    if(!phase||stable!==2||verified.has(phase))continue
    assert.equal(result,0x50)
    const expected=phase>2?[[0,2,0,7],[0,2,0,8]]:[[0,2,0,0]]
    expected.push([29,2,0,254],[237,2,0,100])
    const oam=read('PPU OAM',256)
    assert.deepEqual([...oam.slice(0,4*expected.length)],expected.flat())
    for(let slot=expected.length;slot<64;slot++)assert.equal(oam[4*slot],255)
    verified.add(phase)
}
assert.equal(verified.size,4)
console.log('PASS ares cartridge logic and DMA OAM in four sprite-size/mask modes')

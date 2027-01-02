import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL,fileURLToPath} from 'node:url';

const [corePath, romPath, labelsPath, region, mapper] = process.argv.slice(2);
const core = pathToFileURL(resolve(corePath));
const {default:create} = await import(core);
const emu = await create({locateFile:p=>fileURLToPath(new URL(p,core))});
const regionBytes = new TextEncoder().encode(region+'\0');
let ptr = emu._ares_fc_alloc(regionBytes.length);
emu.HEAPU8.set(regionBytes, ptr);
emu._ares_fc_set_region(ptr);
emu._ares_fc_free(ptr);
const rom = readFileSync(romPath);
ptr = emu._ares_fc_alloc(rom.length);
emu.HEAPU8.set(rom,ptr);
assert.ok(emu._ares_fc_load(ptr,rom.length),emu.UTF8ToString(emu._ares_fc_error()));
emu._ares_fc_free(ptr);
const nodes=Object.fromEntries(Array.from({length:emu._ares_fc_debug_node_count()},(_,i)=>[emu.UTF8ToString(emu._ares_fc_debug_node_name(i)),i]));
const trace=nodes['CPU Instruction'];
const ram=nodes['CPU RAM'];
assert.notEqual(trace,undefined,'beam trace required');
const labels=Object.fromEntries(readFileSync(labelsPath,'utf8').split('\n').filter(l=>l.startsWith('al ')).map(l=>{const [,addr,name]=l.split(/\s+/);return [name.slice(1),parseInt(addr,16)]}));
const expected=[['sta $2001',32,true],['sta $2001',35,true],['sta $2001',38,true],['sta $2006',64,false],['sta $2005',64,false],['sta $2005',64,true],['stx $2006',64,true],['sta $2000',96,true],['sta $2001',112,true]];
if(mapper==='m30')expected.push([`sta $${labels.bank__conflict.toString(16)},x`,160,true]);
if(mapper==='mmc3')expected.push(['sta $8001',160,true]);
if(mapper==='mmc5')expected.push(['sta $5128,x',160,true]);
expected.push(['sta $2006',200,false],['sta $2005',200,false],['sta $2005',200,true],['stx $2006',200,true],['sta $2001',223,true]);
for(let i=0;i<40;i++)emu._ares_fc_run_frame();
let min=Infinity,max=0,checks=0;
for(let f=0;f<64;f++){
    emu._ares_fc_debug_tracer_set_mask(trace,0);
    emu._ares_fc_debug_tracer_set_enabled(trace,1);
    emu._ares_fc_run_frame();
    const length=emu._ares_fc_debug_tracer_drain();
    const raw=new TextDecoder().decode(new Uint8Array(emu.HEAPU8.buffer,emu._ares_fc_debug_tracer_data(),length));
    emu._ares_fc_debug_tracer_set_enabled(trace,0);
    const entries=raw.split('\0').map(x=>{const m=/^CPU\s+([0-9a-f]+)\s+(.+?)\s+A:[0-9a-f]+.* S:[0-9a-f]+.* PPU:(\d+)\.(\d+)$/i.exec(x);return m&&{asm:m[2],line:+m[3],dot:+m[4]}}).filter(Boolean);
    const actual=[];
    for(let i=0;i+1<entries.length;i++){
        const x=entries[i],y=entries[i+1];
        if(x.line<240&&(/^(sta|stx) \$(200[0156])$/i.test(x.asm)||mapper==='m30'&&x.asm===`sta $${labels.bank__conflict.toString(16)},x`||mapper==='mmc3'&&x.asm==='sta $8001'||mapper==='mmc5'&&x.asm==='sta $5128,x'))actual.push({asm:x.asm,line:y.line,dot:y.dot});
    }
    assert.equal(actual.length,expected.length,`${mapper} ${region} frame ${f}: ${JSON.stringify(actual)}`);
    expected.forEach(([asm,line,critical],i)=>{
        const a=actual[i];
        assert.equal(a.asm,asm);
        assert.equal(a.line,line,`${mapper} ${region}: target line of ${asm}`);
        if(critical){
            assert.ok(a.dot>=257&&a.dot<=320,`${mapper} ${region} ${line} dot ${a.dot}`);
            min=Math.min(min,a.dot);max=Math.max(max,a.dot);checks++;
        }
    });
}
const p=emu._ares_fc_debug_memory_read(ram,0,2048);
assert.equal(emu.HEAPU8[p+labels._failed],0,'no missed marker or failed run');
assert.ok(emu.HEAPU8[p+labels._passed]>=64);
for(let i=0;i<100;i++)emu._ares_fc_run_frame();
const end=emu._ares_fc_debug_memory_read(ram,0,2048);
assert.equal(emu.HEAPU8[end+labels._result],0x50,'stop, marker timeout and rejection checks');
console.log(`${mapper} ${region}: ${checks} HBlank writes on their target lines, completion dots ${min}–${max}`);

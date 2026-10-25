import { afterAll, expect, test } from "bun:test";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { ROOT, STOCK_LIB, link, members } from "../tools";
import { buildArchives } from "../library";
import { DEFAULT_REGION_MEMBERS, MODULE_PROBES, STARTUP_MEMBERS, probe, probeAll, runProbe } from "../checks/mapfile";

let OUT = mkdtempSync(join(tmpdir(), "libnes-mapfile-"));
let PULL = join(ROOT, "tests/fixtures/mapfile-pull");
let HOOK = join(ROOT, "tests/fixtures/slot-filled/probes/main.s");

afterAll(() => {
    rmSync(OUT, { recursive: true, force: true });
});

let REAL = join(OUT, "real");

test("a main-only probe linked against the NROM, UNROM, MMC1 or MMC3 archive pulls only the startup members", () => {
    expect(buildArchives(ROOT, REAL)).toEqual([]);
    for (let mapper of ["nrom", "unrom", "mmc1", "mmc3"]) {
        for (let source of ["probes/main.c", "probes/main.s"]) {
            let result = probe(ROOT, REAL, mapper, source);
            expect(result.error).toBeNull();
            expect(result.cfg).toEndWith(`cfg/libnes-${mapper}.cfg`);
            let pulled = members(result.map).filter((member) => member.archive?.startsWith("libnes-") && !DEFAULT_REGION_MEMBERS.includes(member.name));
            expect(pulled.every((member) => member.archive === `libnes-${mapper}.lib`)).toBe(true);
            expect(pulled.map((member) => member.name).filter((name) => name.startsWith("bank_"))).toEqual([]);
            expect(pulled.map((member) => member.name).sort()).toEqual([...STARTUP_MEMBERS].sort());
            expect(pulled.filter((member) => member.name.startsWith("apu_"))).toEqual([]);
        }
    }
    expect(probeAll(ROOT, REAL)).toEqual([]);
});

test("a probe calling bank_prg and bank_mirror_get pulls exactly those calls and what they import", () => {
    let expected: Record<string, string[]> = {
        nrom: ["bank_mirror_cfg", "bank_mirror_get", "bank_prg", "bank_zero"],
        unrom: ["bank_mirror_cfg", "bank_mirror_get", "bank_misuse", "bank_prg", "bank_restore", "bank_table"],
        mmc1: ["bank_mirror_get", "bank_misuse", "bank_prg", "bank_restore"],
        mmc3: ["bank_mirror_get", "bank_misuse", "bank_prg", "bank_restore"],
    };
    for (let mapper of ["nrom", "unrom", "mmc1", "mmc3"]) {
        expect(runProbe(ROOT, REAL, mapper, "probes/bank.c", expected[mapper])).toEqual([]);
        let result = probe(ROOT, REAL, mapper, "probes/bank.c");
        let pulled = members(result.map).filter((member) => member.archive === `libnes-${mapper}.lib`).map((member) => member.name);
        let ambient = [...STARTUP_MEMBERS, ...DEFAULT_REGION_MEMBERS];
        expect(pulled.filter((name) => !ambient.includes(name)).sort()).toEqual(expected[mapper]);
    }
});

test("a module probe that fills a slot it is not allowed fails naming the slot", () => {
    let oam = MODULE_PROBES.find((entry) => entry.source === "probes/oam.c")!;
    expect(runProbe(ROOT, REAL, "nrom", oam.source, oam.allow, oam.slots)).toEqual([]);
    let errors = runProbe(ROOT, REAL, "nrom", oam.source, oam.allow, []);
    expect(errors).toHaveLength(1);
    expect(errors[0]).toMatch(/^probe oam\.c on nrom: map: slot NMI_OAM holds \d+ bytes, expected empty$/);
});

test("a probe that pulls a member it must not fails naming the member", () => {
    let out = join(OUT, "pull");
    expect(buildArchives(PULL, out, ["nrom"])).toEqual([]);
    expect(runProbe(PULL, out, "nrom", "probes/main.s", [])).toEqual([
        "probe main.s on nrom: map: libnes-nrom.lib(ppu_on.o) is not expected for this probe",
    ]);
    expect(runProbe(PULL, out, "nrom", "probes/main.s", ["ppu_on"])).toEqual([]);
});

test("a probe that fills an optional slot fails naming the slot", () => {
    let out = join(OUT, "slot");
    expect(buildArchives(ROOT, out, ["nrom"])).toEqual([]);
    let errors = runProbe(ROOT, out, "nrom", HOOK, ["nmi_hook", "bank_restore"]);
    expect(errors).toHaveLength(1);
    expect(errors[0]).toMatch(/^probe main\.s on nrom: map: slot NMI_GAME_C holds \d+ bytes, expected empty$/);
});

test("the bank conflict table is sized by the cfg: 8 bytes on 128 KB, 16 on 256 KB, absent on a no-conflict board", () => {
    let object = join(REAL, "probe", "unrom", "bank-c.o");
    expect(probe(ROOT, REAL, "unrom", "probes/bank.c").error).toBeNull();
    let sizes: Record<string, number | null> = {};
    for (let name of ["libnes-unrom", "libnes-unrom-256k", "libnes-unrom-nc"]) {
        let linked = link(join(ROOT, "cfg", `${name}.cfg`), [object], [join(REAL, "lib", "libnes-unrom.lib"), STOCK_LIB], join(REAL, `table-${name}.nes`));
        expect(linked.error).toBeNull();
        let table = members(linked.map).filter((member) => member.name === "bank_table");
        let sized = (segment: string) => new RegExp(`^${segment}\\s+\\w+\\s+\\w+\\s+(\\w+)`, "m").exec(linked.map)?.[1];
        sizes[name] = table.length === 0 ? null : parseInt(sized("BANK_TABLE")!, 16) + (name.endsWith("256k") ? parseInt(sized("BANK_TABLE_HI")!, 16) : 0);
    }
    expect(sizes).toEqual({ "libnes-unrom": 8, "libnes-unrom-256k": 16, "libnes-unrom-nc": null });
});

MAPPERS := nrom cnrom unrom mmc1 mmc2 mmc3 mmc4 mmc5 axrom m30 a53
TOOLCHAIN ?= $(if $(wildcard ../retro65/bin/ca65),../retro65/bin/,)
CA65 ?= $(TOOLCHAIN)ca65
CC65 ?= $(TOOLCHAIN)cc65
AR65 ?= $(TOOLCHAIN)ar65
LD65 ?= $(TOOLCHAIN)ld65
PAK ?= pak

# Debug data records the path of every header. The toolchain finds its own by
# full path, so name them relatively first: no home folder ends up in the paks.
RETRO65_DIR := $(if $(TOOLCHAIN),$(TOOLCHAIN)..,$(shell python3 -c 'import os,shutil,sys; p=shutil.which(sys.argv[1]); print(os.path.relpath(os.path.dirname(os.path.dirname(os.path.realpath(p)))) if p else "")' "$(CA65)" 2>/dev/null))
ASFLAGS := -g -t nes -I asminc $(if $(RETRO65_DIR),-I "$(RETRO65_DIR)/asminc")
CFLAGS := -g -Oirs -t nes -I include $(if $(RETRO65_DIR),-I "$(RETRO65_DIR)/include")

SHARED_S := $(sort $(wildcard src/region_*.s)) $(sort $(filter-out src/region_%,$(wildcard src/*.s)))
SHARED_C := $(sort $(wildcard src/*.c))
SHARED := $(patsubst src/%.s,build/obj/%.o,$(SHARED_S)) $(patsubst src/%.c,build/obj/%.o,$(SHARED_C))

LIBS := $(foreach m,$(MAPPERS),lib/nes-$(m).lib)

.SUFFIXES:
.PHONY: all pak clean

all: $(LIBS)

define MAPPER_LIB
lib/nes-$(1).lib: $$(SHARED) $$(patsubst src/%.s,build/obj/%.o,$$(sort $$(wildcard src/$(1)/*.s))) $$(patsubst src/%.c,build/obj/%.o,$$(sort $$(wildcard src/$(1)/*.c)))
	@mkdir -p lib
	rm -f $$@
	$$(AR65) r $$@ $$^
endef

$(foreach m,$(MAPPERS),$(eval $(call MAPPER_LIB,$(m))))

build/obj/%.o: src/%.s Makefile
	@mkdir -p $(dir $@)
	$(CA65) $(ASFLAGS) --create-dep $@.d -I $(dir $<) -o $@ $<

.PRECIOUS: build/obj/%.s
build/obj/%.s: src/%.c Makefile
	@mkdir -p $(dir $@)
	$(CC65) $(CFLAGS) --create-full-dep $@.d -o $@ $<

build/obj/%.o: build/obj/%.s Makefile
	$(CA65) $(ASFLAGS) --create-dep $@.d -I $(dir $(patsubst build/obj/%,src/%,$<)) -o $@ $<

-include $(wildcard build/obj/*.d build/obj/*/*.d)

pak: all
	@! grep -l -a -E "/(Users|home)/" $(LIBS) || { echo "These archives hold a home folder path"; exit 1; }
	$(PAK) it

clean:
	rm -rf build $(LIBS)

# ld65 emits an intermediate image. Only publish the finalized cartridge.
PROFILE ?= nrom
ROM ?= build/$(PROFILE).nes
NES_LIB ?= nes.lib
MAPPER = $(firstword $(subst -, ,$(PROFILE)))

.PHONY: rom
rom: lib/nes-$(MAPPER).lib $(OBJECTS)
	@test -n "$(OBJECTS)" || { echo 'Set OBJECTS to the game object files'; exit 1; }
	@mkdir -p build
	$(LD65) --remove-dead $(LDFLAGS) -C cfg/nes-$(PROFILE).cfg -o build/$(PROFILE).linked $(OBJECTS) $< "$(NES_LIB)"
	python3 tools/finalize.py build/$(PROFILE).linked "$(ROM)"

.PHONY: check
check: all
	sh tests/check.sh "$(NES_LIB)"

STUDIO_NES_WASM ?= ../studio/app/static/wasm
.PHONY: check-far-auto
check-far-auto: all
	python3 tests/check_far_auto.py "$(CA65)" "$(CC65)" "$(LD65)" "$(NES_LIB)" "$(STUDIO_NES_WASM)"
	python3 tests/check_bank_interleave.py "$(CA65)" "$(LD65)" "$(NES_LIB)" "$(STUDIO_NES_WASM)"

.PHONY: check-chr
check-chr: all
	python3 tests/check_chr.py "$(CA65)" "$(CC65)" "$(LD65)" "$(NES_LIB)" "$(STUDIO_NES_WASM)"
	python3 tests/check_chr_interrupt.py "$(CA65)" "$(LD65)" "$(NES_LIB)" "$(STUDIO_NES_WASM)"
	python3 tests/bench_chr.py "$(CA65)" "$(LD65)" "$(NES_LIB)" "$(STUDIO_NES_WASM)"

.PHONY: check-runtime
check-runtime: check
	python3 tests/run_fceux.py build/check

.PHONY: check-zapper
check-zapper: build/obj/pad_devices.o
	cl65 -t sim6502 -Oirs -I include --obj-path build -o build/zapper tests/zapper.c $<
	sim65 build/zapper

ARES_FC ?= ../ares/build_wasm_cube_regions/wasm/ares-fc.mjs
.PHONY: check-hblank
check-hblank: all
	sh tests/check_hblank.sh "$(CA65)" "$(CC65)" "$(LD65)" "$(NES_LIB)" "$(ARES_FC)"

.PHONY: check-nmi-jobs
check-nmi-jobs: all
	python3 tests/check_nmi_jobs.py "$(CA65)" "$(CC65)" "$(LD65)" "$(NES_LIB)" "$(STUDIO_NES_WASM)"

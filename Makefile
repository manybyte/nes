MAPPERS := nrom cnrom unrom mmc1 mmc2 mmc3 mmc4 mmc5 axrom m30 a53
ASFLAGS := -g -t nes -I asminc
CFLAGS := -g -Oirs -t nes -I include

SHARED_S := $(sort $(wildcard src/region_*.s)) $(sort $(filter-out src/region_%,$(wildcard src/*.s)))
SHARED_C := $(sort $(wildcard src/*.c))
SHARED := $(patsubst src/%.s,build/obj/%.o,$(SHARED_S)) $(patsubst src/%.c,build/obj/%.o,$(SHARED_C))

LIBS := $(foreach m,$(MAPPERS),lib/libnes-$(m).lib)

.SUFFIXES:
.PHONY: all clean

all: $(LIBS)

define MAPPER_LIB
lib/libnes-$(1).lib: $$(SHARED) $$(patsubst src/%.s,build/obj/%.o,$$(sort $$(wildcard src/$(1)/*.s))) $$(patsubst src/%.c,build/obj/%.o,$$(sort $$(wildcard src/$(1)/*.c)))
	@mkdir -p lib
	rm -f $$@
	ar65 r $$@ $$^
endef

$(foreach m,$(MAPPERS),$(eval $(call MAPPER_LIB,$(m))))

build/obj/%.o: src/%.s Makefile
	@mkdir -p $(dir $@)
	ca65 $(ASFLAGS) --create-dep $@.d -I $(dir $<) -o $@ $<

.PRECIOUS: build/obj/%.s
build/obj/%.s: src/%.c Makefile
	@mkdir -p $(dir $@)
	cc65 $(CFLAGS) --create-full-dep $@.d -o $@ $<

build/obj/%.o: build/obj/%.s Makefile
	ca65 $(ASFLAGS) --create-dep $@.d -I $(dir $(patsubst build/obj/%,src/%,$<)) -o $@ $<

-include $(wildcard build/obj/*.d build/obj/*/*.d)

clean:
	rm -rf build $(LIBS)

# ld65 emits an intermediate image. Only publish the finalized cartridge.
PROFILE ?= nrom
ROM ?= build/$(PROFILE).nes
NES_LIB ?= nes.lib
MAPPER = $(firstword $(subst -, ,$(PROFILE)))

.PHONY: rom
rom: lib/libnes-$(MAPPER).lib $(OBJECTS)
	@test -n "$(OBJECTS)" || { echo 'Set OBJECTS to the game object files'; exit 1; }
	@mkdir -p build
	ld65 --remove-dead $(LDFLAGS) -C cfg/libnes-$(PROFILE).cfg -o build/$(PROFILE).linked $(OBJECTS) $< "$(NES_LIB)"
	python3 tools/finalize.py build/$(PROFILE).linked "$(ROM)"

.PHONY: check
check: all
	sh tests/check.sh "$(NES_LIB)"

.PHONY: check-runtime
check-runtime: check
	python3 tests/run_fceux.py build/check

.PHONY: check-zapper
check-zapper: build/obj/pad_devices.o
	cl65 -t sim6502 -Oirs -I include --obj-path build -o build/zapper tests/zapper.c $<
	sim65 build/zapper

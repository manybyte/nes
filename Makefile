MAPPERS := nrom unrom mmc1 mmc3 axrom m30
ASFLAGS := -g --remove-dead -t nes -I asminc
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

build/obj/%.o: src/%.s
	@mkdir -p $(dir $@)
	ca65 $(ASFLAGS) -I $(dir $<) -o $@ $<

build/obj/%.s: src/%.c
	@mkdir -p $(dir $@)
	cc65 $(CFLAGS) -o $@ $<

build/obj/%.o: build/obj/%.s
	ca65 $(ASFLAGS) -I $(dir $(patsubst build/obj/%,src/%,$<)) -o $@ $<

clean:
	rm -rf build $(LIBS)

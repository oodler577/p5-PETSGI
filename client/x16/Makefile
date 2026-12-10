PROG8C ?= prog8c
TASS ?= 64tass
X16NET ?= /opt/x16net

.PHONY: all catalog clean
all: PETSGI-X16.PRG x16net.bin

loader.prg: loader.p8 $(X16NET)/prog8/x16net.p8
	$(PROG8C) -target cx16 -srcdirs $(X16NET)/prog8 loader.p8

PETSGI-X16.PRG: bootstrap.asm loader.prg
	$(TASS) -o $@ bootstrap.asm

x16net.bin: $(X16NET)/bin/x16net.bin
	cp $< $@

catalog: .catalog/PETSGI-X16.PRG x16net.bin

.catalog/PETSGI-X16.PRG: bootstrap.asm loader.p8 $(X16NET)/prog8/x16net.p8
	mkdir -p .catalog
	sed '/str default_url =/s/hello-world\.cgi/catalog.cgi/' loader.p8 > .catalog/loader.p8
	cp bootstrap.asm .catalog/
	cd .catalog && $(PROG8C) -target cx16 -srcdirs "$(abspath $(X16NET))/prog8" loader.p8
	cd .catalog && $(TASS) -o PETSGI-X16.PRG bootstrap.asm

clean:
	rm -rf .catalog
	rm -f loader.prg loader.asm loader.vice-mon-list PETSGI-X16.PRG x16net.bin

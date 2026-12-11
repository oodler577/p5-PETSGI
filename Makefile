VERSION := $(shell perl -MExtUtils::MakeMaker -e 'print MM->parse_version("lib/PETSGI.pm")')
DIST := PETSGI-$(VERSION)
ARCHIVE := $(DIST).tar.gz

.PHONY: test clean clean2 prepare

test:
	prove -lr t

clean: clean2
	dzil clean

clean2:
	rm -rf -- blib
	rm -f -- pm_to_blib MYMETA.json MYMETA.yml

prepare: clean
	dzil test
	dzil build
	mkdir -p releases
	mv -- "$(ARCHIVE)" "releases/$(ARCHIVE)"
	git add -- "releases/$(ARCHIVE)"
	git status --short
	@echo "Review the archive before tagging and uploading to CPAN."

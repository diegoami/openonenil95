# One-Nil 95 reconstruction. ORIGINAL is the owner's private 1-095.EXE; only the targets marked (*)
# open it. `build`, `verify` and `test` do not.
PYTHON   ?= python3
ORIGINAL ?= .cache/orig/1-095.EXE
GAMEDIR  ?= $(dir $(ORIGINAL))
ORIGINAL96 ?= .cache/ref96/1-0.EXE

.PHONY: help bootstrap bootstrap-pascal fetch unpack analyze build build-mixed verify compiler turbo season differential mutate \
        run-compare edition-delta check-records progress test check-private clean

help:
	@echo "bootstrap         check nasm and install the pinned Python packages"
	@echo "bootstrap-pascal  build Free Pascal for i8086 into .cache/fpc (mixed builds)"
	@echo "fetch             copy the private One-Nil95 folder from the configured rclone remote"
	@echo "unpack        (*) verify the original and write the unpacked image and MZ to .cache"
	@echo "analyze       (*) regenerate the disassembly in src/gen (committed)"
	@echo "build             assemble and link build/1-095.EXE from source"
	@echo "build-mixed       the same with the Pascal routines: build/1-095-mixed.EXE"
	@echo "verify            compare build/1-095.EXE with the pinned digests"
	@echo "compiler          SOURCE=file or folder: take Turbo Pascal 7.0 from your own copy"
	@echo "turbo             compile src/tp7 with the private Turbo Pascal 7.0 and compare every byte"
	@echo "differential  (*) run original and Pascal routines side by side under Unicorn"
	@echo "season        (*) play whole seasons in the emulator: original against the mixed build"
	@echo "mutate            change the Pascal in one place at a time; list changes the comparison misses"
	@echo "run-compare   (*) play one match week in DOSBox: original, rebuilt, mixed"
	@echo "edition-delta (*) refresh inventory/edition-delta.tsv (also needs the 96 executable)"
	@echo "check-records (*) check the record types against the 95 code and save"
	@echo "progress      (*) measure and write inventory/progress.json and routines.tsv"
	@echo "test              public tests; private ones run when the original is present"
	@echo "check-private     refuse tracked game bytes"
	@echo "clean             remove build/ (keeps .cache)"

bootstrap:
	@command -v nasm >/dev/null || { echo "nasm is missing (apt install nasm)"; exit 1; }
	@nasm -v
	$(PYTHON) -m pip install -q -r requirements.txt

bootstrap-pascal:
	tools/bootstrap_fpc.sh

fetch:
	rclone copy onenildrive:One-Nil95 $(GAMEDIR)

$(ORIGINAL):
	@echo "The private executable $(ORIGINAL) is missing: run 'make fetch' or set ORIGINAL=path."; exit 1

unpack: $(ORIGINAL)
	@mkdir -p .cache/unpacked
	@rm -f .cache/unpacked/image.bin .cache/unpacked/1-095.EXE
	$(PYTHON) unpack.py $(ORIGINAL) .cache/unpacked/image.bin .cache/unpacked/1-095.EXE

analyze: $(ORIGINAL)
	$(PYTHON) tools/generate.py $(ORIGINAL) src/gen

build:
	$(PYTHON) tools/build.py

build-mixed:
	$(PYTHON) tools/build.py --mixed

verify:
	$(PYTHON) tools/verify.py

compiler:
	$(PYTHON) tools/unpack_compiler.py "$(SOURCE)"

turbo: build
	$(PYTHON) tools/turbo.py

differential: $(ORIGINAL)
	$(PYTHON) tools/differential.py $(ORIGINAL) --save $(GAMEDIR)SAVE1.1-0 --league $(GAMEDIR)ENGL-94.DAT

season: $(ORIGINAL)
	$(PYTHON) tools/season.py $(ORIGINAL) $(GAMEDIR) --players 2

mutate:
	for unit in helpers matchaux start; do $(PYTHON) tools/mutate.py build/1-095.EXE src/pas/$$unit.pas || exit 1; done
	for unit in career finance season studio runtime; do $(PYTHON) tools/mutate.py build/1-095.EXE src/pas/$$unit.pas --sample 150 || exit 1; done
	$(PYTHON) tools/mutate.py build/1-095.EXE src/pas/compet.pas --sample 150 --rounds 6
	for unit in match matchday; do $(PYTHON) tools/mutate.py build/1-095.EXE src/pas/$$unit.pas --sample 60 --rounds 3 || exit 1; done

run-compare: $(ORIGINAL)
	$(PYTHON) tools/run_dosbox.py $(GAMEDIR) original=$(ORIGINAL) built=build/1-095.EXE \
	    mixed=build/1-095-mixed.EXE --step 0.5 --out build/dosbox/match --keys $$(cat config/match.keys)
	$(PYTHON) tools/run_dosbox.py $(GAMEDIR) original=$(ORIGINAL) built=build/1-095.EXE \
	    mixed=build/1-095-mixed.EXE --step 0.5 --out build/dosbox/week --keys $$(cat config/week.keys)
	$(PYTHON) tools/run_dosbox.py $(GAMEDIR) original=$(ORIGINAL) built=build/1-095.EXE \
	    mixed=build/1-095-mixed.EXE --step 0.5 --out build/dosbox/newgame --keys $$(cat config/newgame.keys)
	$(PYTHON) tools/run_dosbox.py $(GAMEDIR) original=$(ORIGINAL) built=build/1-095.EXE \
	    mixed=build/1-095-mixed.EXE --step 0.3 --out build/dosbox/desk --keys $$(cat config/desk.keys)
	$(PYTHON) tools/run_dosbox.py $(GAMEDIR) original=$(ORIGINAL) built=build/1-095.EXE \
	    mixed=build/1-095-mixed.EXE --step 0.3 --out build/dosbox/screens --keys $$(cat config/screens.keys)

edition-delta: $(ORIGINAL)
	$(PYTHON) tools/edition_delta.py $(ORIGINAL) $(ORIGINAL96) inventory/edition-delta.tsv

check-records: $(ORIGINAL)
	$(PYTHON) tools/savefile.py $(ORIGINAL) $(GAMEDIR)SAVE1.1-0 $(GAMEDIR)ENGL-94.DAT

progress: $(ORIGINAL)
	$(PYTHON) tools/progress.py $(ORIGINAL)

test:
	ORIGINAL=$(ORIGINAL) $(PYTHON) -m unittest discover -t . -s . -v

check-private:
	$(PYTHON) tools/check_private.py $(GAMEDIR)

clean:
	rm -rf build

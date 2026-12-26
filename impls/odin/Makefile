STEPS = step0_repl step1_read_print step2_eval step3_env \
        step4_if_fn_do step5_tco step6_file step7_quote \
        step8_macros step9_try stepA_mal

BINS = $(addprefix bin/,$(STEPS))

SOURCES = $(wildcard src/mal/*.odin)

all: $(BINS)

bin/%: src/%/main.odin
	mkdir -p bin
	odin build src/$*/ -out:$@ -collection:mal=lib

clean:
	rm -rf bin

.PHONY: all clean

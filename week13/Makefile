SHELL := /bin/bash

# ---- simulation settings ----
# REPS: replicates per group; ALPHA: FDR cutoff; NRUNS: simulations for `make rerun`
REPS  ?= 3
ALPHA ?= 0.05
NRUNS ?= 5

# ---- files ----
COUNTS      := counts.csv
DESIGN      := design.csv
EDGER       := edger.csv
DESEQ2      := deseq2.csv
RESULTS_DIR := results
RUNS_DIR    := runs

# The Biostar Handbook scripts (installed with `bio code`) live in src/r.
SIM_R    := src/r/simulate_counts.r
EDGER_R  := src/r/edger.r
DESEQ2_R := src/r/deseq2.r

.PHONY: all simulate edger deseq2 de evaluate compare rerun clean print

all: simulate de evaluate compare

print:
	@echo "REPS=$(REPS) ALPHA=$(ALPHA) NRUNS=$(NRUNS)"

# ---- 1. simulate a count matrix with known changed/unchanged genes ----
$(COUNTS):
	Rscript $(SIM_R) -r $(REPS)

# design.csv is written by the same command as counts.csv
$(DESIGN): $(COUNTS)

simulate: $(COUNTS)

# ---- 2. differential expression with both methods ----
$(EDGER): $(COUNTS) $(DESIGN)
	Rscript $(EDGER_R) -c $(COUNTS) -d $(DESIGN)

$(DESEQ2): $(COUNTS) $(DESIGN)
	Rscript $(DESEQ2_R) -c $(COUNTS) -d $(DESIGN)

edger:  $(EDGER)
deseq2: $(DESEQ2)
de: edger deseq2

# ---- 3. TP / FP / TN / FN and scores for each method ----
evaluate: de
	Rscript src/evaluate.r $(EDGER)  $(COUNTS) edgeR  $(RESULTS_DIR) $(ALPHA)
	Rscript src/evaluate.r $(DESEQ2) $(COUNTS) DESeq2 $(RESULTS_DIR) $(ALPHA)

# ---- 4. do edgeR and DESeq2 agree? ----
compare: evaluate
	Rscript src/compare_methods.r $(RESULTS_DIR)

# ---- 5. rerun the whole thing NRUNS times to see run-to-run variation ----
rerun:
	@for i in $$(seq 1 $(NRUNS)); do \
		d=$(RUNS_DIR)/run$$i; \
		rm -rf $$d; mkdir -p $$d; \
		ln -s ../../src $$d/src; \
		echo "=== simulation run $$i ==="; \
		$(MAKE) -C $$d -f ../../Makefile all REPS=$(REPS) ALPHA=$(ALPHA) > $$d/log.txt 2>&1 \
			|| { echo "run $$i failed, see $$d/log.txt"; exit 1; }; \
	done
	Rscript src/summarize_runs.r $(RUNS_DIR) $(RESULTS_DIR)/rerun_summary.csv

clean:
	rm -rf $(COUNTS) $(DESIGN) $(EDGER) $(DESEQ2) $(RESULTS_DIR) $(RUNS_DIR)

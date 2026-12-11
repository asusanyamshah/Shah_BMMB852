SHELL := /bin/bash

# ---- data ----
DESIGN_URL := https://data.biostarhandbook.com/data/design.mrsa.2026.csv
COUNTS_URL := https://data.biostarhandbook.com/data/gene_counts.mrsa.2026.csv
DESIGN     := design.csv
COUNTS     := counts.csv

# ---- settings (change on the command line, e.g. make plots FDR=0.01) ----
OUT  ?= results
FDR  ?= 0.05
NTOP ?= 500

.PHONY: all data plots theirs clean realclean

all: data plots theirs

$(DESIGN):
	curl -sSfL -o $@ $(DESIGN_URL)

$(COUNTS):
	curl -sSfL -o $@ $(COUNTS_URL)

data: $(DESIGN) $(COUNTS)

# ---- my PCA plot, heatmap and DE table ----
$(OUT)/pca.png: $(DESIGN) $(COUNTS) src/plot_pca_heatmap.r
	Rscript src/plot_pca_heatmap.r -c $(COUNTS) -d $(DESIGN) -o $(OUT) -f $(FDR) -n $(NTOP)

plots: $(OUT)/pca.png

# ---- the course's versions, for comparison (scripts from `bio code`) ----
$(OUT)/theirs_pca.pdf: $(DESIGN) $(COUNTS)
	mkdir -p $(OUT)
	Rscript src/r/plot_pca.r -c $(COUNTS) -d $(DESIGN) -o $@

edger.csv: $(DESIGN) $(COUNTS)
	Rscript src/r/edger.r -c $(COUNTS) -d $(DESIGN) -o $@

$(OUT)/theirs_heatmap.pdf: edger.csv $(DESIGN)
	mkdir -p $(OUT)
	Rscript src/r/plot_heatmap.r -c edger.csv -d $(DESIGN) -o $@

theirs: $(OUT)/theirs_pca.pdf $(OUT)/theirs_heatmap.pdf

clean:
	rm -rf $(OUT) edger.csv

realclean: clean
	rm -f $(DESIGN) $(COUNTS)
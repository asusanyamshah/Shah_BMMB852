SHELL := /bin/bash
 
DESIGN_URL := https://data.biostarhandbook.com/data/design.airway.2026.csv
COUNTS_URL := https://data.biostarhandbook.com/data/gene_counts.airway.2026.csv
DESIGN     := design.csv
COUNTS     := counts.csv
 
# change on the command line, e.g. make all FDR=0.01
OUT ?= results
FDR ?= 0.05
TOP ?= 10
 
.PHONY: all data enrichment clean realclean
 
all: data enrichment
 
$(DESIGN):
	curl -sSfL -o $@ $(DESIGN_URL)
 
$(COUNTS):
	curl -sSfL -o $@ $(COUNTS_URL)
 
data: $(DESIGN) $(COUNTS)
 
# DE analysis, g:Profiler enrichment and the plot
$(OUT)/enrichment.png: $(DESIGN) $(COUNTS) src/enrichment.r
	Rscript src/enrichment.r -c $(COUNTS) -d $(DESIGN) -o $(OUT) -f $(FDR) -t $(TOP)
 
enrichment: $(OUT)/enrichment.png
 
clean:
	rm -rf $(OUT)
 
realclean: clean
	rm -f $(DESIGN) $(COUNTS)
 
# Week 15: Functional enrichment

I ran a differential expression analysis on the airway data (dexamethasone vs
control), then a functional enrichment analysis on the DE genes and plotted
the top terms.

## How to run

```sh
bioinfo
pixi add r-gprofiler2
make all
```

`make all` downloads the design file and count matrix and runs
`src/enrichment.r`. The DE table, the enrichment table and the plot
(`enrichment.png`) all go into `results/`. g:Profiler runs online, so you need
an internet connection.

The DE analysis uses edgeR. Each cell line was measured with and without Dex,
so I used a paired design to remove differences between the cell lines. For
the enrichment I ran g:Profiler (GO, KEGG, Reactome) separately on the up and
down genes, with all 12,752 tested genes as the background.

## Results

**DE genes:** 2,563 genes are DE at FDR < 0.05 (1,439 up and 1,124 down in
  Dex), and 685 of them change more than 2-fold.
**CRISPLD2:** the paper's main finding reproduces. CRISPLD2 is up about
  6-fold in Dex (FDR = 1.6e-07).
**Enrichment:** 274 terms are enriched in the up genes and 178 in the down
  genes. Genes up in Dex point to signaling, cell communication and cell
  adhesion. Genes down in Dex point to development, cell differentiation and
  the extracellular matrix.

Many of the top terms are very broad, like "developmental process". With
more than a thousand genes in each list, the biggest GO terms collect the most
hits and get the smallest p-values.
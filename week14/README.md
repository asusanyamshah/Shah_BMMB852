# Week 14: PCA and heatmap

I wrote a script that makes a PCA plot and a heatmap from the MRSA design file
and count matrix, then compared it with the plots from the course scripts.

## How to run

```sh
bioinfo
pixi add r-gplots   
bio code            
make all
```

`make all` downloads the data, runs my script (`src/plot_pca_heatmap.r`) and
runs the course's `plot_pca.r` and `plot_heatmap.r`. Everything goes into
`results/`.

My script filters out low-count genes with edgeR (1,797 of 2,928 kept), runs
PCA on the 500 most variable genes, runs a DE analysis with edgeR, and draws
the heatmap using only the DE genes (FDR < 0.05).

## What the plots show

**PCA:** PC1 explains 91.2% of the variance and separates NT from NaP
  perfectly. NT3 sits a bit apart from NT1 and NT2 on PC2, but PC2 is only
  4.4%, so it's a small difference.
**Heatmap:** 972 genes are DE (476 up in NaP, 496 up in NT), and 492 of them
  change more than 2-fold. The heatmap splits into two clean blocks, and the
  clustering groups the samples into NT and NaP without being told the groups.
  The genes that drop the most in NaP include the `spl` proteases and other
  virulence genes like `hyl`, `sbi` and `lukH`.

**Does it look like a successful experiment?** Yes. The replicates agree
closely (correlation 0.98 within groups vs 0.86 between), and the groups
separate clearly. The course's plots show the same thing.

## Compared with the course's code

Both versions show the same result. The course PCA gives PC1 87% / PC2 6%
because it uses DESeq2 instead of edgeR. What I improved:

**Clustered samples:** the course heatmap keeps the samples in file order,
  while mine clusters them, which shows the groups come out of the data on
  their own.
**Better colors:** blue–white–red instead of red–green, which is hard to
  read for colorblind people, and the group colors come from `design.csv`.
**Readable labels:** a group color bar on the heatmap, and no unreadable
  wall of gene IDs.
**Simpler:** one script does the DE analysis and both plots, and it doesn't
  need gplots, ggplot2 or DESeq2.
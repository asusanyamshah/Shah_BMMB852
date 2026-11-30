# Week 13: Evaluating DE methods on simulated data

This assignment simulated an RNA-seq count matrix where the changed genes are known, ran
edgeR and DESeq2 on it, and checked how well each one found the real changes.

## How to run

Needs R with `edgeR`, `DESeq2` and `PROPER`. The course scripts go in `src/r`
(from `bio code`) and my evaluation scripts are in `src/`.

```sh
bio code
make all      
make rerun    
```

The simulation made 20,000 genes. 1,000 of them were changed, and only 238 of
those changes are big enough to detect with 3 replicates. The truth is the
`state` column in `counts.csv` (YES = changed). There is no `filter` column;
each method just drops low-count genes, so `src/evaluate.r` scores all 20,000
genes and counts a dropped changed gene as a false negative.

## Results (FDR < 0.05)

| method | TP | FP | TN | FN | precision | sensitivity | F1 | MCC |
|---|---|---|---|---|---|---|---|---|
| edgeR  | 143 | 8  | 18,992 | 857 | 0.947 | 0.143 | 0.248 | 0.359 |
| DESeq2 | 169 | 20 | 18,980 | 831 | 0.894 | 0.169 | 0.284 | 0.378 |

Most false negatives were never tested at all: 759 of edgeR's 857 and 675 of
DESeq2's 831 were dropped for low counts. The totals match the course's
`evaluate_results.r` (151 edgeR calls, 189 DESeq2 calls).

**Do edgeR and DESeq2 agree?** Mostly. 148 genes are significant in both,
3 only in edgeR and 41 only in DESeq2. DESeq2 tests more genes (6,426 vs 4,745)
and calls more of them significant.

**Which is more accurate?** They're about even overall. edgeR is more precise:
its observed FDR was 5.3%, right at the promised 5%. DESeq2 finds more real
changes, but its observed FDR was 10.6%. So I'd trust edgeR's calls more, and
use DESeq2 if catching more changes matters more than a few extra false ones.

## Looking at some errors (edgeR)

| gene | call | A1, A2, A3 | B1, B2, B3 | log2FC | FDR |
|---|---|---|---|---|---|
| GENE-792   | FP | 0, 0, 6 | 387, 9449, 222 | 10.6 | 0.047 |
| GENE-5301  | FP | 735, 869, 831 | 454, 429, 398 | -0.9 | 0.012 |
| GENE-9492  | FN | 8193, 4485, 5671 | 12677, 15316, 13508 | 1.2 | 0.052 |
| GENE-12760 | FN | 7163, 7094, 5265 | 4840, 5088, 5285 | -0.4 | 0.593 |

- **GENE-792**: one outlier sample (B2 = 9,449) creates a huge fold change, so
  it just squeaks under the cutoff even though the gene wasn't changed.
- **GENE-5301**: tight replicates about 2-fold apart. It looks like a real
  change but happened by chance. This is the kind of error a 5% FDR allows.
- **GENE-9492**: a real 2.2-fold change, but group A is noisy, so it missed
  the cutoff by a hair (0.052).
- **GENE-12760**: a real change, but only ~1.3-fold, which is too small to tell
  apart from normal variation with 3 replicates.

In short, false positives come from chance or outliers, and false negatives
come from changes that are small, noisy, or have too few reads.

## Rerunning the simulation

The numbers change every run because the counts are random, but the pattern
doesn't. Over 5 reruns (mean ± sd):

| method | TP | FP | precision | F1 | MCC |
|---|---|---|---|---|---|
| edgeR  | 142 ± 13 | 6.8 ± 1.6 | 0.954 ± 0.011 | 0.247 ± 0.020 | 0.359 ± 0.017 |
| DESeq2 | 163 ± 11 | 29 ± 5.7  | 0.849 ± 0.030 | 0.273 ± 0.017 | 0.360 ± 0.018 |

In every run DESeq2 found about 20 more true positives but several times more
false positives, and the two tied on MCC. Both found only ~15% of the 1,000
changed genes, because with 3 replicates most changes are too small or too
low-count to detect.
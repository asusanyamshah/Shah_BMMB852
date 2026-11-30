### Confusion counts and scores

| method | subset | TP | FP | TN | FN | sensitivity | specificity | precision | observed_FDR | accuracy | F1 | MCC |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| edgeR | all_genes | 143 |  8 | 18992 | 857 | 0.143 | 1.000 | 0.947 | 0.053 | 0.957 | 0.248 | 0.359 |
| edgeR | tested_genes | 143 |  8 |  4496 |  98 | 0.593 | 0.998 | 0.947 | 0.053 | 0.978 | 0.730 | 0.740 |
| DESeq2 | all_genes | 169 | 20 | 18980 | 831 | 0.169 | 0.999 | 0.894 | 0.106 | 0.957 | 0.284 | 0.378 |
| DESeq2 | tested_genes | 169 | 20 |  6081 | 156 | 0.520 | 0.997 | 0.894 | 0.106 | 0.973 | 0.658 | 0.670 |

### edgeR vs DESeq2 agreement

| category | genes |
|---|---|
| significant in both |   148 |
| edgeR only |     3 |
| DESeq2 only |    41 |
| significant in neither | 19808 |
| identical call (TP/FP/TN/FN) | 19956 |

Genes with a different call between methods: 44

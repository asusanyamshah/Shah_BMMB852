#!/usr/bin/env Rscript
#
# PCA plot and clustered heatmap from a count matrix and a design file.
#
# Usage:
#   Rscript src/plot_pca_heatmap.r -c counts.csv -d design.csv -o results
#
# Steps:
#   1. match the design samples to the count matrix columns
#   2. drop low-count genes (edgeR filterByExpr) and normalize (TMM)
#   3. PCA on the most variable genes, in log2 CPM
#   4. differential expression with edgeR (quasi-likelihood F test)
#   5. heatmap of the DE genes as row z-scores, clustered by correlation
#
# Needs only edgeR and optparse; the plots use base R graphics.

suppressPackageStartupMessages({
  library(optparse)
  library(edgeR)
})

opts <- parse_args(OptionParser(option_list = list(
  make_option(c("-c", "--counts"), default = "counts.csv",
              help = "count matrix [%default]"),
  make_option(c("-d", "--design"), default = "design.csv",
              help = "design file [%default]"),
  make_option(c("-o", "--outdir"), default = "results",
              help = "output folder [%default]"),
  make_option(c("-f", "--fdr"), type = "double", default = 0.05,
              help = "FDR cutoff for genes in the heatmap [%default]"),
  make_option(c("-n", "--ntop"), type = "integer", default = 500,
              help = "number of most variable genes used for the PCA [%default]"),
  make_option(c("-m", "--max_genes"), type = "integer", default = 1000,
              help = "most significant DE genes drawn in the heatmap [%default]")
)))

dir.create(opts$outdir, showWarnings = FALSE, recursive = TRUE)
out <- function(name) file.path(opts$outdir, name)

# ---- read the inputs ----
design <- read.csv(opts$design, stringsAsFactors = FALSE, check.names = FALSE)
counts <- read.csv(opts$counts, stringsAsFactors = FALSE, check.names = FALSE)

# Find the design column whose values are the count matrix column names.
matches <- sapply(design, function(x) all(as.character(x) %in% names(counts)))
if (!any(matches)) stop("no column in ", opts$design, " matches the columns of ", opts$counts)
sample_col <- names(design)[which(matches)[1]]
if (!"group" %in% names(design)) stop(opts$design, " needs a 'group' column")

samples <- design[[sample_col]]
group   <- factor(design$group, levels = unique(design$group))

mat <- as.matrix(counts[, samples])
storage.mode(mat) <- "numeric"
ids <- counts[[1]]
rownames(mat) <- ids

# Gene labels: the gene name when there is one, otherwise the id.
labels <- ids
if ("name" %in% names(counts)) {
  nm <- counts$name
  labels <- ifelse(is.na(nm) | nm == "", ids, nm)
}

# Colors: use the design file's colors when present.
if ("color" %in% names(design)) {
  grp_col <- c(tapply(design$color, group, function(x) x[1]))
} else {
  pal <- c("#005B8E", "#AA4B00", "#2E7D32", "#6A1B9A", "#8E8E00", "#00838F")
  grp_col <- setNames(pal[seq_along(levels(group))], levels(group))
}
samp_col <- unname(grp_col[as.character(group)])

# ---- filter and normalize ----
y    <- DGEList(mat, group = group)
keep <- filterByExpr(y)
y    <- y[keep, , keep.lib.sizes = FALSE]
y    <- calcNormFactors(y)
logcpm <- cpm(y, log = TRUE, prior.count = 2)

save_plot <- function(name, draw, width = 7, height = 6) {
  pdf(out(paste0(name, ".pdf")), width = width, height = height)
  draw()
  invisible(dev.off())
  png(out(paste0(name, ".png")), width = width, height = height, units = "in", res = 150)
  draw()
  invisible(dev.off())
}

# ---- PCA ----
v   <- apply(logcpm, 1, var)
top <- order(v, decreasing = TRUE)[seq_len(min(opts$ntop, length(v)))]
pca <- prcomp(t(logcpm[top, ]))
pct <- 100 * pca$sdev^2 / sum(pca$sdev^2)
xy  <- pca$x[, 1:2]

draw_pca <- function() {
  par(mar = c(5, 5, 4, 2))
  plot(xy, type = "n",
       xlim = range(xy[, 1]) * 1.3, ylim = range(xy[, 2]) * 1.3,
       xlab = sprintf("PC1 (%.1f%% of variance)", pct[1]),
       ylab = sprintf("PC2 (%.1f%% of variance)", pct[2]),
       main = sprintf("PCA of the %d most variable genes (log2 CPM)", length(top)))
  abline(h = 0, v = 0, col = "grey85", lty = 2)
  points(xy, pch = 21, bg = samp_col, col = "grey20", cex = 2.2)
  text(xy, labels = samples, pos = 3, offset = 1, cex = 0.85)
  legend("topright", legend = names(grp_col), pt.bg = grp_col, pch = 21,
         pt.cex = 1.6, bty = "n")
}
save_plot("pca", draw_pca)

# ---- differential expression ----
X   <- model.matrix(~group)
y   <- estimateDisp(y, X)
fit <- glmQLFit(y, X)
qlf <- glmQLFTest(fit, coef = 2)
tt  <- topTags(qlf, n = Inf, sort.by = "PValue")$table
tt  <- data.frame(id = rownames(tt), name = labels[match(rownames(tt), ids)],
                  tt, check.names = FALSE, stringsAsFactors = FALSE)
write.csv(tt, out("de_results.csv"), row.names = FALSE)

de <- tt[tt$FDR < opts$fdr, ]
hm_ids <- head(de$id, opts$max_genes)
if (length(hm_ids) < 2) {
  warning("fewer than 2 genes pass FDR < ", opts$fdr, "; plotting the 50 lowest p-values instead")
  hm_ids <- head(tt$id, 50)
}

# ---- heatmap ----
z <- t(scale(t(logcpm[hm_ids, , drop = FALSE])))
z[is.na(z)] <- 0
z[z >  2.5] <-  2.5
z[z < -2.5] <- -2.5

row_hc <- hclust(as.dist(1 - cor(t(z))), method = "average")
col_hc <- hclust(as.dist(1 - cor(z)),    method = "average")

show_names <- nrow(z) <= 60
hm_cols <- colorRampPalette(c("#2166AC", "#F7F7F7", "#B2182B"))(101)

draw_heatmap <- function() {
  heatmap(z, Rowv = as.dendrogram(row_hc), Colv = as.dendrogram(col_hc),
          scale = "none", col = hm_cols, zlim = c(-2.5, 2.5),
          ColSideColors = samp_col, labCol = samples,
          labRow = if (show_names) labels[match(hm_ids, ids)] else NA,
          cexRow = 0.7, cexCol = 1, margins = c(6, if (show_names) 8 else 2),
          main = sprintf("%d DE genes (FDR < %.2f), row z-score of log2 CPM",
                         nrow(z), opts$fdr))
  par(fig = c(0, 1, 0, 1), new = TRUE, mar = c(0, 0, 0, 0))
  plot.new()
  legend("topleft", inset = 0.01, bty = "n", cex = 0.8,
         legend = c(names(grp_col), "low", "average", "high"),
         fill = c(grp_col, "#2166AC", "#F7F7F7", "#B2182B"))
}
save_plot("heatmap", draw_heatmap, width = 7, height = if (show_names) 9 else 8)

# ---- summary printed to the screen and saved ----
r      <- cor(logcpm)
same   <- outer(as.character(group), as.character(group), "==")
upper  <- upper.tri(r)
lv     <- levels(group)

summary_lines <- c(
  sprintf("samples matched on design column: %s", sample_col),
  sprintf("genes in file: %d, kept after filterByExpr: %d", nrow(mat), sum(keep)),
  sprintf("library sizes (millions): %s",
          paste(sprintf("%s=%.2f", samples, colSums(mat) / 1e6), collapse = ", ")),
  sprintf("PCA on %d genes: PC1 %.1f%%, PC2 %.1f%%, PC3 %.1f%%",
          length(top), pct[1], pct[2], pct[3]),
  "PC1/PC2 coordinates:",
  paste(sprintf("  %s (%s): %.1f, %.1f", samples, group, xy[, 1], xy[, 2]), collapse = "\n"),
  sprintf("DE genes at FDR < %.2f: %d (%d higher in %s, %d higher in %s); heatmap shows %d",
          opts$fdr, nrow(de), sum(de$logFC > 0), lv[2], sum(de$logFC < 0), lv[1], length(hm_ids)),
  sprintf("DE genes with |log2FC| > 1: %d", sum(abs(de$logFC) > 1)),
  sprintf("sample correlation (log2 CPM): within groups mean %.4f (min %.4f), between groups mean %.4f (min %.4f)",
          mean(r[upper & same]), min(r[upper & same]), mean(r[upper & !same]), min(r[upper & !same])),
  "top 10 DE genes:",
  paste(capture.output(print(head(tt[, c("id", "name", "logFC", "logCPM", "FDR")], 10),
                             row.names = FALSE, digits = 3)), collapse = "\n"),
  sprintf("files: %s", paste(out(c("pca.png", "pca.pdf", "heatmap.png", "heatmap.pdf",
                                    "de_results.csv", "summary.txt")), collapse = ", ")))

writeLines(summary_lines, out("summary.txt"))
cat(summary_lines, sep = "\n")
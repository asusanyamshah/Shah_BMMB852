#!/usr/bin/env Rscript
#
# Differential expression + functional enrichment for the airway data.
#
# Usage:
#   Rscript src/enrichment.r -c counts.csv -d design.csv -o results
#
# Steps:
#   1. edgeR DE analysis, Dex vs Ctrl, paired by cell line (~ celltype + group)
#   2. split the DE genes (FDR < 0.05) into up and down in Dex
#   3. g:Profiler enrichment (GO, KEGG, Reactome) for each list, using all
#      tested genes as the background
#   4. bar plot of the top terms for each list
#
# Needs edgeR, optparse and gprofiler2 (g:Profiler needs an internet connection).

suppressPackageStartupMessages({
  library(optparse)
  library(edgeR)
  library(gprofiler2)
})

opts <- parse_args(OptionParser(option_list = list(
  make_option(c("-c", "--counts"), default = "counts.csv", help = "count matrix [%default]"),
  make_option(c("-d", "--design"), default = "design.csv", help = "design file [%default]"),
  make_option(c("-o", "--outdir"), default = "results",    help = "output folder [%default]"),
  make_option(c("-f", "--fdr"), type = "double", default = 0.05,
              help = "FDR cutoff for DE genes [%default]"),
  make_option(c("-t", "--top"), type = "integer", default = 10,
              help = "terms shown per panel in the plot [%default]")
)))

dir.create(opts$outdir, showWarnings = FALSE, recursive = TRUE)
out <- function(name) file.path(opts$outdir, name)

# ---- read the inputs ----
design <- read.csv(opts$design, stringsAsFactors = FALSE)
counts <- read.csv(opts$counts, stringsAsFactors = FALSE, check.names = FALSE)

samples  <- design$sample
group    <- factor(design$group, levels = unique(design$group))   # Ctrl first
celltype <- factor(design$celltype)

mat <- as.matrix(counts[, samples])
storage.mode(mat) <- "numeric"
rownames(mat) <- counts$id
gene_name <- setNames(counts$name, counts$id)

# ---- differential expression (paired by cell line) ----
X    <- model.matrix(~celltype + group)
y    <- DGEList(mat, group = group)
keep <- filterByExpr(y, group = group)
y    <- y[keep, , keep.lib.sizes = FALSE]
y    <- calcNormFactors(y)
y    <- estimateDisp(y, X)
fit  <- glmQLFit(y, X)
qlf  <- glmQLFTest(fit, coef = ncol(X))       # the last coefficient is Dex vs Ctrl
tt   <- topTags(qlf, n = Inf, sort.by = "PValue")$table
tt   <- data.frame(id = rownames(tt), name = gene_name[rownames(tt)], tt,
                   stringsAsFactors = FALSE, check.names = FALSE)
write.csv(tt, out("de_results.csv"), row.names = FALSE)

de   <- tt[tt$FDR < opts$fdr, ]
strip <- function(x) sub("\\..*$", "", x)     # ENSG00000103196.12 -> ENSG00000103196
up   <- strip(de$id[de$logFC > 0])
down <- strip(de$id[de$logFC < 0])
bg   <- strip(tt$id)

# ---- functional enrichment with g:Profiler ----
sources <- c("GO:BP", "GO:MF", "GO:CC", "KEGG", "REAC")
gres <- gost(query = list(up = up, down = down), organism = "hsapiens",
             custom_bg = bg, domain_scope = "custom", sources = sources,
             correction_method = "g_SCS", user_threshold = 0.05,
             significant = TRUE, evcodes = TRUE)

if (is.null(gres)) {
  enr <- data.frame(query = character(), source = character(), term_id = character(),
                    term_name = character(), p_value = numeric(), term_size = integer(),
                    intersection_size = integer(), stringsAsFactors = FALSE)
} else {
  enr <- gres$result
  enr <- enr[, !sapply(enr, is.list), drop = FALSE]   # drop list columns (parents)
  enr <- enr[order(enr$query, enr$p_value), ]
}
write.csv(enr, out("enrichment.csv"), row.names = FALSE)

# ---- plot ----
src_col <- c("GO:BP" = "#4C72B0", "GO:MF" = "#55A868", "GO:CC" = "#8172B2",
             "KEGG" = "#C44E52", "REAC" = "#DD8452")

plot_terms <- function(tab, title) {
  tab <- head(tab[order(tab$p_value), ], opts$top)
  if (nrow(tab) == 0) {
    plot.new(); title(main = title, sub = "no significant terms")
    return(invisible())
  }
  tab <- tab[nrow(tab):1, ]                    # most significant at the top
  score <- -log10(tab$p_value)
  lab <- ifelse(nchar(tab$term_name) > 55,
                paste0(substr(tab$term_name, 1, 52), "..."), tab$term_name)
  bp <- barplot(score, horiz = TRUE, names.arg = lab, las = 1, cex.names = 0.75,
                col = src_col[tab$source], border = NA, main = title,
                xlab = "-log10 adjusted p-value", xlim = c(0, max(score) * 1.15))
  text(score, bp, labels = tab$intersection_size, pos = 4, cex = 0.7)
}

draw <- function() {
  par(mfrow = c(2, 1), mar = c(4, 22, 3, 2))
  plot_terms(enr[enr$query == "up", ],
             sprintf("Up in Dex (%d genes): top enriched terms", length(up)))
  legend("bottomright", legend = names(src_col), fill = src_col, border = NA,
         bty = "n", cex = 0.75)
  plot_terms(enr[enr$query == "down", ],
             sprintf("Down in Dex (%d genes): top enriched terms", length(down)))
  mtext("numbers = DE genes in the term", side = 1, line = 2.5, adj = 1, cex = 0.7)
}

pdf(out("enrichment.pdf"), width = 9, height = 10); draw(); invisible(dev.off())
png(out("enrichment.png"), width = 9, height = 10, units = "in", res = 150); draw(); invisible(dev.off())

# ---- summary ----
crispld2 <- tt[!is.na(tt$name) & tt$name == "CRISPLD2", c("id", "name", "logFC", "logCPM", "FDR")]
count_by <- function(q) {
  x <- enr[enr$query == q, ]
  if (nrow(x) == 0) return("none")
  tb <- table(x$source)
  paste(sprintf("%s=%d", names(tb), tb), collapse = ", ")
}
top_terms <- function(q) {
  x <- head(enr[enr$query == q, c("source", "term_id", "term_name", "p_value", "intersection_size")], opts$top)
  if (nrow(x) == 0) return("  none")
  capture.output(print(x, row.names = FALSE, digits = 3))
}

lines <- c(
  sprintf("genes in file: %d, tested after filterByExpr: %d", nrow(mat), nrow(tt)),
  sprintf("DE genes at FDR < %.2f: %d (%d up in Dex, %d down in Dex)",
          opts$fdr, nrow(de), length(up), length(down)),
  sprintf("DE genes with |log2FC| > 1: %d", sum(abs(de$logFC) > 1)),
  "CRISPLD2:",
  if (nrow(crispld2)) capture.output(print(crispld2, row.names = FALSE, digits = 3)) else "  not in the tested genes",
  sprintf("significant terms, up in Dex: %d (%s)", sum(enr$query == "up"), count_by("up")),
  sprintf("significant terms, down in Dex: %d (%s)", sum(enr$query == "down"), count_by("down")),
  "top terms, up in Dex:",   top_terms("up"),
  "top terms, down in Dex:", top_terms("down"),
  sprintf("files: %s", paste(out(c("de_results.csv", "enrichment.csv", "enrichment.png",
                                    "enrichment.pdf", "summary.txt")), collapse = ", ")))

writeLines(lines, out("summary.txt"))
cat(lines, sep = "\n")
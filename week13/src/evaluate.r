#!/usr/bin/env Rscript
#
# Evaluate a differential expression result against the simulated truth.
#
# Usage:
#   Rscript src/evaluate.r <results.csv> <counts.csv> <label> [outdir] [alpha]
#
# Example:
#   Rscript src/evaluate.r edger.csv counts.csv edgeR results 0.05
#
# The truth comes from counts.csv (column `state`, YES = changed, NO = unchanged).
# Every simulated gene is scored, including genes the method removed before
# testing: a removed gene can never be called significant, so a removed
# changed gene is a false negative.
#
# Writes:
#   <outdir>/<label>_metrics.csv   TP FP TN FN + scores, for all genes and tested genes
#   <outdir>/<label>_calls.csv     per-gene truth, method FDR and call
#   <outdir>/<label>_errors.csv    only the FP and FN genes, with counts and statistics
#
# Only base R is used.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 3) {
  stop("usage: evaluate.r <results.csv> <counts.csv> <label> [outdir] [alpha]")
}
res_file    <- args[1]
counts_file <- args[2]
label       <- args[3]
outdir      <- if (length(args) >= 4) args[4] else "results"
alpha       <- if (length(args) >= 5) as.numeric(args[5]) else 0.05

dir.create(outdir, showWarnings = FALSE, recursive = TRUE)

res <- read.csv(res_file,    stringsAsFactors = FALSE, check.names = FALSE)
cnt <- read.csv(counts_file, stringsAsFactors = FALSE, check.names = FALSE)

# ---- truth: from the simulated counts ----
is_changed <- function(x) toupper(trimws(x)) %in% c("YES", "CHANGED", "TRUE")
truth <- is_changed(cnt$state)

# ---- the method's FDR for every simulated gene ----
idx    <- match(cnt$name, res$name)
tested <- !is.na(idx) & !is.na(res$FDR[idx])
fdr    <- ifelse(tested, res$FDR[idx], 1)   # untested genes are not significant
sig    <- fdr < alpha

call <- ifelse(truth &  sig, "TP",
        ifelse(!truth & sig, "FP",
        ifelse(!truth & !sig, "TN", "FN")))

# ---- scoring formulas ----
score <- function(call) {
  TP <- sum(call == "TP"); FP <- sum(call == "FP")
  TN <- sum(call == "TN"); FN <- sum(call == "FN")
  div <- function(a, b) if (b == 0) NA_real_ else a / b

  sensitivity <- div(TP, TP + FN)
  specificity <- div(TN, TN + FP)
  precision   <- div(TP, TP + FP)
  fdr_obs     <- div(FP, TP + FP)
  accuracy    <- div(TP + TN, TP + TN + FP + FN)
  f1          <- div(2 * TP, 2 * TP + FP + FN)
  mcc_den     <- sqrt(as.numeric(TP + FP) * (TP + FN) * (TN + FP) * (TN + FN))
  mcc         <- div(as.numeric(TP) * TN - as.numeric(FP) * FN, mcc_den)

  data.frame(TP = TP, FP = FP, TN = TN, FN = FN,
             sensitivity = sensitivity, specificity = specificity,
             precision = precision, observed_FDR = fdr_obs,
             accuracy = accuracy, F1 = f1, MCC = mcc)
}

metrics <- rbind(
  cbind(method = label, subset = "all_genes",    score(call)),
  cbind(method = label, subset = "tested_genes", score(call[tested])))

num <- sapply(metrics, is.numeric)
metrics[num] <- lapply(metrics[num], function(x) round(x, 4))
write.csv(metrics, file.path(outdir, paste0(label, "_metrics.csv")), row.names = FALSE)

# ---- per-gene calls ----
calls <- data.frame(name = cnt$name, state = cnt$state, tested = tested,
                    FDR = fdr, call = call, stringsAsFactors = FALSE)
write.csv(calls, file.path(outdir, paste0(label, "_calls.csv")), row.names = FALSE)

# ---- FP and FN genes, with the raw counts and the method's statistics ----
sample_cols <- setdiff(names(cnt), c("name", "state", "FDR"))
stat_cols   <- intersect(c("baseMeanA", "baseMeanB", "log2FoldChange", "PValue", "FDR"),
                         names(res))
stats <- res[idx, stat_cols, drop = FALSE]
names(stats)[names(stats) == "FDR"] <- "method_FDR"
rownames(stats) <- NULL

errors <- data.frame(call = call, name = cnt$name, state = cnt$state,
                     tested = tested, cnt[sample_cols], stats,
                     check.names = FALSE, stringsAsFactors = FALSE)
errors <- errors[call %in% c("FP", "FN"), , drop = FALSE]
# FPs first, then FNs that were tested (most interesting), then untested FNs
errors <- errors[order(errors$call != "FP", !errors$tested,
                       -rowSums(errors[sample_cols])), , drop = FALSE]
write.csv(errors, file.path(outdir, paste0(label, "_errors.csv")), row.names = FALSE)

# ---- short report ----
cat(sprintf("\n=== %s (FDR < %.2f) ===\n", label, alpha))
cat(sprintf("simulated genes: %d, changed: %d, tested by %s: %d\n",
            nrow(cnt), sum(truth), label, sum(tested)))
print(metrics, row.names = FALSE)
cat(sprintf("\nFP/FN genes written to %s\n",
            file.path(outdir, paste0(label, "_errors.csv"))))

## ---------------------------------------------------------------------------
## own_data/run_own_data.R  --  no need to edit
##
## Tests whether the free-text responses in your data add predictive
## information beyond your other predictors. Describe your data in
## own_data/settings.R, then run from the repository root:
##
##   Rscript own_data/run_own_data.R     (or source() it in R/RStudio)
##
## Steps (each is cached in OWN_OUTPUT, so an interrupted run resumes):
##   1. text embeddings of all free-text responses (local language model)
##   2. repeated nested cross-validation of the baseline model, every model
##      extended by a combination of free-text responses, and a text-only
##      model; corrected repeated k-fold t-test of each Delta R^2
##   3. a single cross-validation run for the example responses whose
##      prediction improved most
## Output (in OWN_OUTPUT):
##   summary_<embedding>.csv               R^2, Delta R^2, 95% CI and p per model
##   examples_<embedding>_<outcome>.csv    example responses
## See wiki/8-Using-your-own-data.md for how to read them.
## ---------------------------------------------------------------------------

local({
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f)) setwd(dirname(dirname(normalizePath(f))))
})
if (!file.exists("own_data/setup.R")) stop("Run run_own_data.R from the repository root.")
source("own_data/setup.R")
dir.create(OWN_OUTPUT, showWarnings = FALSE, recursive = TRUE)

emb      <- OWN_EMBEDDING
outcomes <- names(own_outcomes())

## --- 1. text embeddings --------------------------------------------------------
embed_dataset(emb, "OWN")

## --- 2. repeated nested cross-validation ------------------------------------------
jobs <- expand.grid(outcome = outcomes, rep = seq_len(N_REPEATS), stringsAsFactors = FALSE)
run_job <- function(i) run_nested_repeat(emb, "OWN", jobs$outcome[i], jobs$rep[i])
n_cores <- min(OWN_CORES, nrow(jobs))
if (n_cores > 1) {
  cl <- parallel::makeCluster(n_cores)
  parallel::clusterCall(cl, setwd, getwd())
  parallel::clusterEvalQ(cl, source("own_data/setup.R"))
  parallel::clusterExport(cl, c("jobs", "emb"))
  invisible(parallel::parLapplyLB(cl, seq_len(nrow(jobs)), run_job))
  parallel::stopCluster(cl)
} else {
  invisible(lapply(seq_len(nrow(jobs)), run_job))
}

## --- 3. example responses (single cross-validation run) ---------------------------
for (o in outcomes) {
  run_analysis(emb, "OWN", o)
  r <- readRDS(result_file(emb, "OWN", o))
  ex <- cbind(text_response = r$example_group, r$examples)
  write.csv(ex, file.path(OWN_OUTPUT, paste0("examples_", emb, "_", o, ".csv")),
            row.names = FALSE, fileEncoding = "UTF-8")
}

## --- summary -------------------------------------------------------------------
groups     <- names(own_groups())
designated <- paste(groups, collapse = "+")   # the model with all free-text responses
summary <- do.call(rbind, lapply(outcomes, function(o) {
  n <- collect_nested(emb, "OWN", o)
  tests <- n$tests[, c("model", "delta", "ci_lo", "ci_hi", "t", "df", "p")]
  s <- merge(n$main[, c("model", "r2", "r2_sd")], tests, by = "model", all.x = TRUE)
  ## order: baseline, extended models (fewest responses first), text-only
  ord <- ifelse(s$model == "none", 0,
                ifelse(s$model == "text_only", 1e6, 1 + lengths(strsplit(s$model, "+", fixed = TRUE))))
  s <- s[order(ord, s$model), ]
  data.frame(outcome = o,
             n = n$folds$n_train[1] + n$folds$n_test[1],   # all analysed participants
             model = s$model,
             designated_test = s$model == designated,
             s[, -1], row.names = NULL)
}))
out_file <- file.path(OWN_OUTPUT, paste0("summary_", emb, ".csv"))
write.csv(summary, out_file, row.names = FALSE)

num <- vapply(summary, is.numeric, logical(1))
shown <- summary
shown[num] <- lapply(shown[num], function(x) signif(x, 3))
print(shown, row.names = FALSE)
message("\nWritten: ", out_file,
        "\nThe designated test of whether the free-text responses add predictive",
        "\ninformation is the model with all responses (designated_test = TRUE);",
        "\nthe other extended models are descriptive (p not corrected).")

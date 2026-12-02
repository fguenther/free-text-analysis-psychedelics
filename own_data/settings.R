## ---------------------------------------------------------------------------
## own_data/settings.R  --  the only file you need to edit
##
## Describes your data for own_data/run_own_data.R, which tests whether
## free-text responses add predictive information beyond your other
## predictors, with the same pipeline as in the article (text embeddings,
## PCA within folds, elastic net, repeated nested cross-validation, corrected
## repeated k-fold t-test). See wiki/8-Using-your-own-data.md.
##
## The settings below run the example in own_data/example_data.csv (taken
## from the synthetic APEQ data of this repository).
## ---------------------------------------------------------------------------

## your data: a CSV file (UTF-8, comma-separated, header row), one row per
## participant
OWN_FILE <- "own_data/example_data.csv"

## columns with free-text responses (one or more). Empty cells count as
## missing; participants with a missing response are left out of the
## analysis of every outcome, so that all models are compared on the same
## participants.
OWN_TEXTS <- c("experience")

## outcome columns (numeric); each outcome is analysed separately
OWN_OUTCOMES <- c("well_being_change", "flexibility_change")

## other predictors: the baseline model. Character columns enter as factors;
## formula terms such as "a * b" (main effects and interaction) are allowed.
OWN_PREDICTORS <- c("age", "gender", "education", "language",
                    "dose", "strength", "valence", "mood", "preparedness",
                    "ebi", "ceq")

## optional: a column with the language of the responses (only reported in
## the sample counts); NULL if there is none
OWN_LANGUAGE <- "language"

## embedding model, as defined in R/config.R: "e5" (multilingual-e5-large,
## main analysis of the article) or "bge" (BAAI/bge-m3, longer texts)
OWN_EMBEDDING <- "e5"

## number of text principal components per free-text response (the article
## uses 20); must be clearly smaller than the number of participants
OWN_NPRIN <- 20

## repeated nested cross-validation: OWN_REPEATS x 10 outer folds (the article
## uses 10 repeats; fewer repeats are faster but give less precise estimates)
OWN_REPEATS <- 10

## number of parallel R processes (1 = sequential)
OWN_CORES <- max(1, parallel::detectCores() - 2)

## where embeddings and results are written (kept apart from the article's
## results in data/ and results/)
OWN_OUTPUT <- "own_data/output"

## ---------------------------------------------------------------------------
## own_data/setup.R  --  no need to edit
##
## Loads the pipeline of the article (R/) and adds your data, described in
## own_data/settings.R, as an extra dataset "OWN". The pipeline files
## themselves are not changed: this file only adds two functions for reading
## your data (texts_own, prepare_own), routes the dataset "OWN" to them, and
## redirects all output to OWN_OUTPUT. Sourced by own_data/run_own_data.R
## (and by its parallel worker processes).
## ---------------------------------------------------------------------------

for (f in c("config", "embed", "datasets", "models", "nested")) {
  source(file.path("R", paste0(f, ".R")))
}
source("own_data/settings.R")

## --- settings for the pipeline ----------------------------------------------
DATA_EMBEDDINGS <- file.path(OWN_OUTPUT, "embeddings")
RESULTS_DIR     <- OWN_OUTPUT
NESTED_DIR      <- file.path(OWN_OUTPUT, "nested")
NPRIN           <- OWN_NPRIN
N_REPEATS       <- OWN_REPEATS
NPRIN_GRID      <- list(OWN = OWN_NPRIN)   # no sweep over the number of PCs

## --- names --------------------------------------------------------------------
## free-text responses ("text groups") and outcomes get plain names, as they
## are used in column and file names
own_name <- function(x) gsub("[^A-Za-z0-9]+", "_", x)
own_groups <- function() {
  g <- setNames(OWN_TEXTS, own_name(OWN_TEXTS))
  stopifnot("OWN_TEXTS: names must differ after removing special characters" =
              !anyDuplicated(names(g)))
  g   # group name -> column
}
own_outcomes <- function() setNames(OWN_OUTCOMES, own_name(OWN_OUTCOMES))   # label -> column

## --- reading your data ---------------------------------------------------------
read_own <- function() {
  d <- read.csv(OWN_FILE, fileEncoding = "UTF-8", stringsAsFactors = FALSE,
                check.names = FALSE)
  needed  <- c(OWN_TEXTS, OWN_OUTCOMES, all.vars(reformulate(OWN_PREDICTORS)), OWN_LANGUAGE)
  missing <- setdiff(needed, names(d))
  if (length(missing)) stop("Columns not found in ", OWN_FILE, ": ", paste(missing, collapse = ", "))
  d
}

## a free-text response as it is embedded; empty responses are missing
own_text <- function(x) {
  x <- str_squish(as.character(x))
  x[x == ""] <- NA
  x
}

## all distinct non-empty responses, per text group (input of embed.R)
texts_own <- function() {
  d <- read_own()
  lapply(own_groups(), function(col) {
    x <- own_text(d[[col]])
    unique(paste0(TEXT_PREFIX, x[!is.na(x)]))
  })
}

## analysis-ready data, in the format of prepare_<dataset>() in R/datasets.R
prepare_own <- function(emb) {
  d <- read_own()
  flow <- list(raw = nrow(d))

  for (v in all.vars(reformulate(OWN_PREDICTORS))) {
    if (is.character(d[[v]]) || is.logical(d[[v]])) d[[v]] <- factor(d[[v]])
  }
  for (v in OWN_OUTCOMES) {
    if (!is.numeric(d[[v]])) stop("Outcome ", v, " is not numeric.")
  }
  lang <- OWN_LANGUAGE
  if (is.null(lang)) {
    d$own_language_ <- "unknown"
    lang <- "own_language_"
  }

  cache  <- readRDS(embedding_file(emb, "OWN"))
  groups <- own_groups()
  for (g in names(groups)) {
    x     <- own_text(d[[groups[[g]]]])
    valid <- !is.na(x)
    txt   <- ifelse(valid, paste0(TEXT_PREFIX, x), NA_character_)
    d[[paste0(g, "_text")]] <- txt
    e <- matrix(NA_real_, nrow(d), ncol(cache[[g]]$embedding))
    e[valid, ] <- embeddings_for(txt[valid], cache[[g]])
    d <- attach_embedding(d, e, g, valid)
  }

  list(
    data      = d,
    outcomes  = own_outcomes(),
    groups    = names(groups),
    text_cols = setNames(paste0(names(groups), "_text"), names(groups)),
    language  = lang,
    flow      = flow,
    predictor_blocks = list(other = all.vars(reformulate(OWN_PREDICTORS))),
    facts     = list(),
    make_sample = function(outcome) {
      complete_sample(d, outcome, OWN_PREDICTORS, names(groups), lang)
    }
  )
}

## --- route the dataset "OWN" to the functions above ------------------------------
prepare_dataset_article <- prepare_dataset
dataset_texts_article   <- dataset_texts
prepare_dataset <- function(emb, dataset) {
  if (dataset == "OWN") prepare_own(emb) else prepare_dataset_article(emb, dataset)
}
dataset_texts <- function(dataset) {
  if (dataset == "OWN") texts_own() else dataset_texts_article(dataset)
}

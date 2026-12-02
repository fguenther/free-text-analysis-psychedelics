# 8. Using the pipeline on your own data

[← Repository map](7-Repository-map.md) · [Home](Home.md)

You can use the pipeline of the article to test whether the free-text
responses in **your** study add predictive information beyond the other
variables you collected. You only describe your data in one settings file;
the analysis itself is the code that produced the results of the article,
unchanged.

## What you need

* The software listed in [Reproducing the analysis](5-Reproducing-the-analysis.md)
  (R, and Python for the text embeddings; no GPU).
* Your data as one **CSV file** (UTF-8, comma-separated, a header row), with
  **one row per participant** and
  * one or more columns with **free-text responses**,
  * one or more numeric **outcomes**,
  * the **other predictors** you want to compare against (numeric or
    categorical).

The language model runs on your own computer: **no response leaves your
machine**. The two models in [`R/config.R`](../R/config.R) are multilingual
(*multilingual-e5-large*, used in the article, and *bge-m3*, which reads longer
texts).

## Three steps

**1. Put your data file** into the repository folder, for example
`own_data/my_study.csv`. Data files are not tracked by git, so they are not
uploaded if you push your copy anywhere (see `.gitignore`).

**2. Describe your data** in [`own_data/settings.R`](../own_data/settings.R):

```r
OWN_FILE       <- "own_data/my_study.csv"
OWN_TEXTS      <- c("describe_experience", "anything_else")    # free-text columns
OWN_OUTCOMES   <- c("depression_followup")                     # outcome columns
OWN_PREDICTORS <- c("age", "gender", "phq9_baseline", "gad7_baseline")
OWN_LANGUAGE   <- NULL      # or the column with the language of the responses
```

The other settings (embedding model, number of text components, number of
repeats, parallel processes) have the values used in the article; they are
explained in the file.

**3. Run** from the repository folder:

```
Rscript own_data/run_own_data.R
```

or `source("own_data/run_own_data.R")` in R/RStudio. Everything is written to
`own_data/output/` (also not tracked by git). As in the main pipeline, every
step is cached, so an interrupted run continues where it stopped.

Without changes, the settings run an **example**,
[`own_data/example_data.csv`](../own_data/example_data.csv): the synthetic
APEQ data of this repository (one free-text response, two outcomes,
eleven other predictors). Running it once is a good way to check your
installation before you use your own data.

## What the run does

The same steps as in the article (see [From text to numbers](2-From-text-to-numbers.md)
and [Models and evaluation](3-Models-and-evaluation.md)):

1. **Text embeddings** of every response, with the local language model.
2. For each outcome, **models** on the same participants: the **baseline**
   model with your other predictors, the baseline **extended by** every
   combination of your free-text responses (20 principal components each),
   and a **text-only** model. The PCA of the embeddings is computed within the
   training folds only.
3. **Repeated nested cross-validation** (10 × 10 outer folds, elastic net
   hyperparameters tuned in 5 inner folds) gives each model's held-out R², and
   the **corrected repeated k-fold t-test** gives a 95% confidence interval and
   p-value for each ΔR² against the baseline.
4. A single cross-validation run picks the **example responses** whose
   prediction improved most when the text was added.

Participants with a missing outcome, predictor or free-text response are
left out of the analysis of that outcome (so that all models are compared on
exactly the same people); empty responses count as missing.

## Reading the output

**`summary_e5.csv`**: one row per outcome and model.

| Column | Meaning |
|---|---|
| `outcome`, `n` | outcome and number of analysed participants |
| `model` | `none` = baseline; response names joined by `+` = baseline extended by these responses; `text_only` = free-text responses alone |
| `designated_test` | `TRUE` for the model with **all** free-text responses |
| `r2`, `r2_sd` | held-out R² (mean over the outer folds) and its SD across folds |
| `delta`, `ci_lo`, `ci_hi` | ΔR² against the baseline, with 95% confidence interval |
| `t`, `df`, `p` | corrected repeated k-fold t-test of ΔR² |

**Which test counts.** With several free-text responses, picking the best of
several extended models afterwards would overstate the evidence. As in the
article, treat the model with all responses (`designated_test = TRUE`) as the
test of whether your free-text responses add predictive information, and the
other combinations as descriptive: their p-values are not corrected for
multiple comparisons. With one free-text response there is only one extended
model.

**`examples_e5_<outcome>.csv`**: the responses whose held-out prediction
improved most (`improvement` = reduction of the absolute prediction error;
`shift` = change of the predicted value), for the single response that adds
most. As in the article, these are illustrations for a qualitative reading,
not a test. They contain your participants' responses, so treat the file like
your raw data.

## Good to know

* **Sample size.** The number of text components (`OWN_NPRIN`, 20 by default)
  must be clearly smaller than the number of participants in a training fold.
  The smallest dataset of the article had 229 participants.
* **Runtime.** On a desktop computer with 16 cores, the example (958
  participants, one free-text response, two outcomes) took about 9 minutes
  after the embeddings with `OWN_REPEATS <- 2`; with the default of 10
  repeats, expect about 15 to 30 minutes, plus a few minutes for the
  embeddings. The runtime grows with the number of participants and, above
  all, with the number of free-text responses (every combination is a
  model). For a first look, set `OWN_REPEATS <- 2`.
* **What a ΔR² means.** A reliable ΔR² shows that the responses contain
  information about the outcome that your other predictors do not capture. It
  does not show *which* information; the example responses help to form an
  idea. If a free-text question asks about the outcome itself (e.g. "How are
  you feeling now?" for current mood), a gain is expected and says little.
* **Other analyses of the article** (the sweep over the number of components,
  the overlap analysis, the tables and figures of the manuscript) are not
  run for your data.

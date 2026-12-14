# Result provenance

`original/` preserves exported results from the two completed MATLAB studies. Local workstation paths were replaced with `<ORIGINAL_PROJECT_ROOT>` in three CSV path fields; numerical values were not edited. Historical hash manifests refer to the original experiment, before packaging changes. Original PNGs retain their labels and recorded metrics. Participant labels are dataset record IDs, not names; do not redistribute derivative results or plots without checking the source data terms.

- Study I: `original/study_1_sensor_placement/results/summary/` contains 51 configurations, 255 fold rows and 459 out-of-fold participant rows. Split and preprocessing manifests are under `verification/`.
- Study II: `original/study_2_cross_dataset/results/REPORT_PER_IL_PROFESSORE/dati/` contains 357 model–participant evaluations, 117 participant–network summaries, and metric summaries with bootstrap intervals. The run folder additionally preserves checkpoint-selection CSVs and three CEBS examples.
- `position_correlation.csv` and `generalization_summary.csv` are compact plotting tables extracted from the original full-precision aggregate CSVs. QRS F1 is stored as a fraction in the compact generalization table.
- `figures/cebs_*_original.png` are original saved MATLAB previews, not simulated signals or ensemble outputs.

Participant SD describes variation between people, not a standard error. CEBS summaries first average scores across five fold models for each participant. Position ranking is exploratory. The numerical check is reproducible with `python scripts/verify_saved_results.py`; it does not rerun inference or validate clinical performance.

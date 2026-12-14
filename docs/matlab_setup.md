# MATLAB setup and run guide

The original project documentation specifies MATLAB R2024b. The implementation uses Deep Learning Toolbox and Signal Processing Toolbox; a clean-install toolbox dependency check has not yet been performed. The source comments, variable names and entrypoint names are retained where practical to preserve the original implementation. Some messages and original figures remain Italian. The English documentation explains their purpose.

## Input files

Download the datasets from their [original sources](../datasets/README.md) under their access terms. The default local layout is:

```text
datasets/local/
  multichannel/  # validated sub2.mat, sub3.mat, sub4.mat, sub5.mat,
                 # sub6.mat, sub7.mat, sub11.mat, sub12.mat, sub13.mat and list.xlsx
  kaisti/        # sub_12.txt through sub_21.txt
  cebs/          # b001.hea/.dat through b020.hea/.dat (basal records)
```

The Multichannel files must match the validated original format and formation metadata; this package does not provide the original validation/conversion stage or claim that a raw download is directly interchangeable. Alternatively, set `SCG_MULTICHANNEL_ROOT`, `SCG_KAISTI_ROOT`, and `SCG_CEBS_ROOT` with MATLAB `setenv` before running. The supplied filter files are used unchanged; their numeric caches each contain 2,835 coefficients. The exact third-party QRS detector is needed for the evaluator: see [Study I dependency](../matlab/study_1_sensor_placement/third_party/README.md) and [Study II dependency](../matlab/study_2_cross_dataset/legacy/third_party/README.md). The detector is not redistributed here.

## Study I — sensor placement

Start a fresh MATLAB session and change the current folder to `matlab/study_1_sensor_placement`.

| Entrypoint | Purpose |
| --- | --- |
| `run_00_preflight_browser.m` | Validate input, split plan, shapes and evaluator controls; no training |
| `run_01_RNN1_ALL16_live.m` to `run_03_RNN3_ALL16_live.m` | Train the all-sensor configuration for one network, five folds each |
| `run_04_RNN1_RANKING_live.m` to `run_06_RNN3_RANKING_live.m` | Train the sixteen single-sensor configurations for one network |
| `run_07_TUTTO_255_TRAINING.m` | Full 255-fit experiment; computationally expensive |
| `run_08_browser_risultati.m`, `run_10_riepilogo_ranking.m` | Browse or summarize locally completed new runs |

## Study II — cross-dataset generalization

Start a separate fresh MATLAB session (to avoid shadowing functions shared by the two projects) and change the current folder to `matlab/study_2_cross_dataset`.

| Entrypoint | Purpose |
| --- | --- |
| `run_00_verifica_dati.m` | Prepare inputs, validate split, source quotas and external-test-only constraint |
| `run_01_training_misto.m` | Train three models over five folds, select checkpoints using source validation, then test |
| `run_02_solo_test.m` | Evaluate already trained compatible checkpoints; weights are not bundled |
| `run_03_rigenera_gif_risultati.m` | Rebuild visual exports from locally saved compatible models/results |

The code may write new caches, manifests and results under each MATLAB project directory. These are ignored by Git; the original output snapshots are isolated under `results/original`. Run preflight after changing paths or code. Do not assume compatibility with archived signatures or bit-identical reruns. This package was statically inspected and its saved results checked, but MATLAB training, preflight and inference were not executed here.

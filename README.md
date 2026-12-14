# SCG-to-ECG Reconstruction Using Deep Learning

**Master's thesis in Biomedical Engineering | Roma Tre University | BioMedia4n6 Lab**

Carlo D’Ambrosio · Academic year 2025/2026

## Overview

Can cardiac mechanical vibrations recorded through seismocardiography (SCG) be translated into ECG-like signals using deep learning? This research examines two factors that influence reconstruction: accelerometer placement and generalization to an independent acquisition domain. Three bidirectional recurrent neural networks were evaluated using synchronized SCG and ECG recordings.

## Experimental design

| Study | Data | Design |
| --- | --- | --- |
| I — Sensor placement | Multichannel (9 included participants) | 16 triaxial accelerometers and their combined 48-channel input; 3 networks × 17 inputs × 5 participant-disjoint folds = 255 selected fits |
| II — Cross-dataset generalization | Multichannel (9) + Kaisti/MCGER (10); CEBS (20) | 3 networks × 5 source-stratified folds = 15 selected fits; CEBS held out entirely from development |

All analyzed recordings were supine. Within each fold, training, validation and testing were participant-disjoint. CEBS contributed neither training data nor checkpoint-selection scores. The 270 selected fits are not independent biological observations.

## Pipeline

SCG acquisition → offline signal preprocessing → overlapping windows → bidirectional recurrent regression → normalized ECG-like waveform → waveform and cardiac-timing evaluation.

- Fixed nominal 5–30 Hz FIR filtering, with forward–backward application; final sampling frequency 250 Hz.
- Four-second windows (1,000 samples), two-second hop; 120-second retained segment (59 windows per participant).
- Channel-wise SCG standardization; median-centered, percentile-scaled ECG target with canonical reference polarity.
- Three sequence-to-sequence recurrent networks (RNN1–RNN3); Adam optimization and validation-based checkpoint selection.
- Participant-level evaluation: Pearson correlation, normalized RMSE, QRS F1, HR MAE and conditional RR error with coverage.

See [methodology](docs/methodology.md) and [datasets](datasets/README.md) for details.

## Selected results

### Study I — Sensor placement

The highest observed mean waveform correlation was **0.651 ± 0.168** for RNN2 with ACC06. This configuration also achieved a QRS F1 of 97.0 ± 4.5% at 50 ms tolerance. Combining all sixteen accelerometers did not consistently improve the mean results. Selection of the best observed sensor is exploratory.

![Sensor placement: mean correlation](results/figures/sensor_placement.png)

### Study II — Cross-dataset generalization

On the independent CEBS test cohort, RNN3 achieved the lowest observed mean heart-rate MAE: **3.62 ± 2.86 bpm** (95% participant-bootstrap CI 2.43–4.95 bpm). However, waveform correlations remained limited, ranging from 0.223 to 0.255 across networks.

| Network | Pearson r (mean ± SD) | HR MAE, bpm (mean ± SD) | QRS F1 at 50 ms (mean ± SD) |
| --- | ---: | ---: | ---: |
| RNN1 | 0.255 ± 0.338 | 9.56 ± 8.08 | 76.7 ± 23.8% |
| RNN2 | 0.234 ± 0.375 | 5.59 ± 4.86 | 80.1 ± 25.6% |
| RNN3 | 0.223 ± 0.388 | 3.62 ± 2.86 | 81.2 ± 26.7% |

![External heart-rate error](results/figures/external_hr_mae.png)

![External waveform correlation](results/figures/external_correlation.png)

CEBS results average metric scores over the five source-fold models within each participant before computing group statistics; they are not ensemble waveforms. The findings suggest partial transfer of cardiac timing with weaker waveform fidelity.

## Limitations

This is an offline research prototype, not a medical device or a clinically validated substitute for ECG. Bidirectional recurrence and forward–backward filtering use future samples. The reconstructed target is normalized and band-limited rather than a calibrated ECG in millivolts. Cohorts are small and supine only; acquisition-metadata uncertainty and automatic, uncertified reference peaks limit interpretation. No independently validated optimal sensor location or diagnostic equivalence is established.

## Original ECG reconstruction examples

![Reference and reconstructed ECG, CEBS b012](results/figures/cebs_b012_original.png)

Original MATLAB test export: RNN3, fold 3, CEBS b012, selected epoch 11. Dark trace: reference ECG; red trace: reconstructed ECG. The plot displays two four-second windows; the metrics in the figure header refer to the full retained evaluation interval. Labels are preserved in their original Italian. This example is not representative of all participants; compare the [central case b013](results/figures/cebs_b013_original.png) and the [difficult case b006](results/figures/cebs_b006_original.png).

## Repository contents and reproducibility

| Directory | Contents |
| --- | --- |
| [`matlab/study_1_sensor_placement`](matlab/study_1_sensor_placement/) | Original MATLAB preprocessing, RNN architectures, training and evaluation scripts for the sensor study |
| [`matlab/study_2_cross_dataset`](matlab/study_2_cross_dataset/) | Original MATLAB source-pooling, balanced training and external testing scripts |
| [`results/original`](results/original/) | Archived original CSV exports, checkpoints' selection metadata, split manifests and selected PNGs (no trained weights) |
| [`results/figures`](results/figures/) | Summary visualizations and original signal comparisons |
| [`scripts`](scripts/) | Python plotting and numerical consistency checks on saved results |
| [`docs`](docs/) | Methodology, setup, audit and release checklist |

### Inspect the results without MATLAB or retraining

```bash
python -m pip install -r requirements.txt
python scripts/verify_saved_results.py
python scripts/plot_summary_results.py
```

The plot tables now use the full-precision original result exports. The numerical audit reproduces all 51 sensor-configuration correlation means and sample SDs from 459 out-of-fold rows, and verifies CEBS participant-averaged correlations, heart-rate MAE and QRS F1. No model was retrained for this packaging step.

### Run the original MATLAB pipeline

The research code was developed using MATLAB R2024b. See [setup and run instructions](docs/matlab_setup.md) and [dataset sources](datasets/README.md). Local dataset paths have been made configurable; the original architecture, preprocessing and training logic are retained. The saved study outputs are archived separately from new runs. Original datasets, trained weights and the external QRS detector are not bundled. End-to-end MATLAB execution has not been re-tested in the review environment; this is a research-code release candidate, not a fully validated standalone reproduction.

## References and acknowledgements

Master's thesis: *From Seismocardiograms to Electrocardiogram-Like Signals: Sensor Placement and Generalization Across Datasets*, Carlo D’Ambrosio, Roma Tre University, 2025/2026. Supervisor: Emanuele Maiorana; final project carried out at BioMedia4n6 Lab.

The recurrent framework draws on [Maiorana, 2024](https://doi.org/10.1007/978-3-031-66694-0_1). The implemented models and preprocessing differ from the original publication. Dataset sources are credited in [datasets/README.md](datasets/README.md).

**Release status:** private review candidate. Confirm permission to share laboratory code, filters, figures and derived data before public release. No project-wide reuse license is asserted. See [release checklist](docs/release_checklist.md).

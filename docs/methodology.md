# Methodology

Summary based on Chapters 2–5 and Appendix A of the master's thesis. This is documentation, not the original implementation.

## Signal processing

Resample paired signals to 800 Hz, crop edges, apply the fixed nominal 5–30 Hz FIR coefficient vector (2,835 coefficients; order 2,834) forward and backward, and resample to 250 Hz. Retain the central 30,000 samples (120 s under the adopted time base). Use four-second windows and two-second hops, giving 59 overlapping windows. Standardize each SCG channel using its own window mean and sample SD; check flat channels. Center the ECG window by its median and scale by the 99th percentile of the absolute centered values, with polarity selected once from the central reference ECG. Do not realign or rescale the prediction after inference. The ECG is the target, never a predictor channel.

## Models

| Network | Layers after sequence input |
| --- | --- |
| RNN1 | BiLSTM(24), ReLU, Dropout(0.50), FC(1), regression loss |
| RNN2 | BiLSTM(64), Dropout(0.20), BiLSTM(32), ReLU, FC(16), ReLU, Dropout(0.10), FC(1), regression loss |
| RNN3 | BiLSTM(64), ReLU, BiLSTM(32), ReLU, FC(16), ReLU, Dropout(0.10), FC(1), regression loss |

BiLSTM widths are hidden units per direction. All recurrent layers return sequences, all models preserve temporal length, and FC layers act at each time step. Input width is 3 or 48 in Study I and 1 in Study II. RNN3 does not use a temporally compressed bottleneck.

## Training and evaluation

Squared-error regression; Adam, mini-batch size 4, epoch-wise shuffling, gradient threshold 10, 20 epochs. Initial learning rate: 0.001 (RNN1), 0.0005 (RNN2/3). Study I's scheduled reductions fall outside the 20-epoch run. Select checkpoints using only validation participants. Keep all windows of a participant in the same split role. Study II uses source-stratified folds and source-balanced training quotas. CEBS is external testing only.

Preserve unique-sample ownership for waveform metrics. Compute conditional RR error together with coverage. For external CEBS, average model-specific metrics per participant, then compute group summaries. Do not treat repeated folds or overlapping windows as independent biological samples.

The original filter coefficient vector and data adapters are necessary for faithful replication; a newly designed filter with similar nominal cutoffs is not an exact substitute. The thesis documents a spreadsheet/MAT-file time-base disagreement for two Multichannel recordings and differences in ECG lead geometry between acquisition domains.

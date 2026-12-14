# Release checklist

This package is intended for private review before public portfolio publication.

## Completed in packaging

- Imported original MATLAB source, exact filter artifacts, split manifests, saved metric exports and six original PNG previews.
- Replaced two machine-specific executable configuration paths and sanitized local paths in archived CSVs. Archived hashes describe pre-packaging files.
- Recomputed sensor correlation summaries and CEBS aggregation using original participant rows; generated new plots from full-precision exports.
- Kept generated experiment outputs separate from archived results and excluded raw data, weights, credentials and unrelated studies from this package.
- Excluded the original third-party detector pending retrieval of its full license notice, and excluded the inherited reference script pending authorship/permission review.

## Before public release

- Obtain supervisor/laboratory permission for source, inherited baseline helpers, filter coefficients, plots, and any thesis material; review dataset terms for participant-level derived metrics and waveform images.
- Obtain the pinned BioSigKit detector and corresponding license; confirm rights before redistribution. See the dependency README in each MATLAB project.
- Decide whether any trained models can be distributed; they are not included. Do not commit raw recordings or generated caches.
- Verify exact data files and toolboxes, run preflight and clean-environment MATLAB tests, then document any required fixes. Saved model signatures belong to the original experiment; changes in file paths or code can invalidate compatibility.
- Choose an appropriate project license only after ownership/permission is established. Review the entire Git history for sensitive or restricted content before changing visibility.
- Link the approved public repository on LinkedIn Featured and Projects.

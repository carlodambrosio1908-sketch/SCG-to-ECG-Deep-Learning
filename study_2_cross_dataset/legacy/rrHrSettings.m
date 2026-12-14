function cfg = rrHrSettings()
% Impostazioni identiche per riferimento e predizione, fissate a priori.
cfg.version = "pan_tompkins_rr_hr_v2.1";
cfg.paddingSeconds = 2;
cfg.refineSeconds = 0.06;
cfg.boundarySeconds = 0.20;
cfg.matchToleranceSeconds = 0.05;
cfg.rrBoundsSeconds = [0.25 2.5];
cfg.minIntervalsForHR = 2;
cfg.defaultFs = 250;
end

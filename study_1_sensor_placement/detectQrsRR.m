function d = detectQrsRR(x, fs, cfg)
% Detector offline: Pan-Tompkins invariato, padding e localizzazione sul segnale.
% Il filtro 5-15 Hz del detector NON modifica l'ECG usato per r/RMSE o training.
if nargin < 3, cfg = rrHrSettings(); end
validateattributes(fs, {'numeric'}, {'scalar','finite','integer','>',40});
d = struct('locations',zeros(0,1),'rrSeconds',zeros(0,1), ...
    'validRR',false(0,1),'hrMean',NaN,'hrMedian',NaN,'polarity',1, ...
    'status',"insufficient_beats",'message',"",'version',cfg.version);
if ~isnumeric(x) || ~isreal(x) || ~isvector(x) || any(~isfinite(x))
    d.status = "invalid_samples"; return;
end
x = double(x(:));
if numel(x) < 2*fs
    d.status = "short_window"; return;
end
z = x-median(x);
if std(z) <= 1e-8*max(1,max(abs(x)))
    d.status = "flat_signal"; return;
end
% Polarity is determined separately, never from the reference ECG.
tails = prctile(z,[1 99]);
if abs(tails(1)) > abs(tails(2)), d.polarity = -1; end
z = z*d.polarity;
pad = min(round(cfg.paddingSeconds*fs),numel(z)-1);
padded = [flipud(z(2:pad+1)); z; flipud(z(end-pad:end-1))];
vendor = fullfile(fileparts(mfilename('fullpath')),'third_party');
if ~strcmp(which('pan_tompkin'),fullfile(vendor,'pan_tompkin.m'))
    addpath(vendor,'-begin');
end
try
    [~,qrs] = pan_tompkin(padded,fs,0);
    % Reflected padding can hide an edge QRS behind its mirrored neighbour.
    % A reverse-time pass repairs ONLY the fixed 200 ms boundary regions.
    [~,reverseQrs] = pan_tompkin(flipud(padded),fs,0);
catch err
    d.status = "detector_error"; d.message = string(err.message); return;
end
qrs = double(qrs(:))-pad;
reverseQrs = numel(padded)+1-double(reverseQrs(:))-pad;
edge = round(cfg.boundarySeconds*fs);
reverseQrs = reverseQrs(reverseQrs>=1 & reverseQrs<=numel(z) & ...
    (reverseQrs<=edge | reverseQrs>numel(z)-edge));
qrs = [qrs;reverseQrs];
qrs = qrs(qrs >= 1 & qrs <= numel(z));
radius = round(cfg.refineSeconds*fs);
for k = 1:numel(qrs)
    first = max(1,qrs(k)-radius); last = min(numel(z),qrs(k)+radius);
    [~,offset] = max(z(first:last));
    qrs(k) = first+offset-1;
end
qrs = unique(qrs);
% Duplicate estimates of the same edge beat are not additional heartbeats.
keep = true(size(qrs));
for k = 2:numel(qrs)
    previous=find(keep(1:k-1),1,'last');
    if qrs(k)-qrs(previous) < round(.2*fs)
        if z(qrs(k)) > z(qrs(previous)), keep(previous)=false;
        else, keep(k)=false;
        end
    end
end
d.locations = qrs(keep);
d.rrSeconds = diff(d.locations)/fs;
d.validRR = d.rrSeconds >= cfg.rrBoundsSeconds(1) & ...
    d.rrSeconds <= cfg.rrBoundsSeconds(2);
if numel(d.rrSeconds) < cfg.minIntervalsForHR, return; end
% Do not discard isolated intervals to manufacture a cleaner HR estimate.
if ~all(d.validRR), d.status = "rr_out_of_analysis_range"; return; end
d.hrMean = 60/mean(d.rrSeconds);
d.hrMedian = 60/median(d.rrSeconds);
d.status = "ok";
end

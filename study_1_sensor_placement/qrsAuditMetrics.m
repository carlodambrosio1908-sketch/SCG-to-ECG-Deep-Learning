function d = qrsAuditMetrics(a,b,fs,toleranceMs,cfg)
% No RR outlier removal: unmatched beats remain FP/FN, not hidden errors.
if nargin < 5, cfg = rrHrSettings(); end
validateattributes(fs,{'numeric'},{'scalar','finite','positive'});
a = double(a(:)); b = double(b(:));
assert(all(a==round(a)) && all(b==round(b)) && all(a>=1) && all(b>=1));
d.matches = qrsAuditMatch(a,b,toleranceMs*fs/1000);
d.tp = size(d.matches,1); d.fp = numel(b)-d.tp; d.fn = numel(a)-d.tp;
d.sensitivity = ratio(d.tp,numel(a)); d.precision = ratio(d.tp,numel(b));
d.f1 = ratio(2*d.tp,2*d.tp+d.fp+d.fn);
d.peakErrorsMs = (b(d.matches(:,2))-a(d.matches(:,1)))/fs*1000;
adjacent = find(all(diff(d.matches,1,1)==1,2));
d.rrPairs = [d.matches(adjacent,:) d.matches(adjacent+1,:)];
d.rrReferenceMs = (a(d.rrPairs(:,3))-a(d.rrPairs(:,1)))/fs*1000;
d.rrPredictionMs = (b(d.rrPairs(:,4))-b(d.rrPairs(:,2)))/fs*1000;
d.rrErrorsMs = d.rrPredictionMs-d.rrReferenceMs;
d.rrCoverage = ratio(numel(d.rrErrorsMs),max(0,numel(a)-1));
d.peakMaeMs = avg(abs(d.peakErrorsMs)); d.peakRmseMs = rmsValue(d.peakErrorsMs);
d.peakBiasMs = avg(d.peakErrorsMs);
d.rrMaeMs = avg(abs(d.rrErrorsMs)); d.rrRmseMs = rmsValue(d.rrErrorsMs);
d.rrBiasMs = avg(d.rrErrorsMs);
[d.hrReference,d.hrReferenceStatus,d.referenceRRMs] = heartRate(a,fs,cfg);
[d.hrPrediction,d.hrPredictionStatus,d.predictionRRMs] = heartRate(b,fs,cfg);
d.hrDifference = d.hrPrediction-d.hrReference;
d.hrAbsoluteError = abs(d.hrDifference);
d.referenceRROutOfRange = sum(d.referenceRRMs<1000*cfg.rrBoundsSeconds(1) | ...
    d.referenceRRMs>1000*cfg.rrBoundsSeconds(2));
d.predictionRROutOfRange = sum(d.predictionRRMs<1000*cfg.rrBoundsSeconds(1) | ...
    d.predictionRRMs>1000*cfg.rrBoundsSeconds(2));
end

function [hr,status,rr] = heartRate(peaks,fs,cfg)
rr = diff(peaks)/fs*1000; hr = NaN; status = "insufficient_intervals";
if numel(rr)<cfg.minIntervalsForHR, return; end
hr = 60000/mean(rr); status = "ok";
if any(rr<1000*cfg.rrBoundsSeconds(1) | rr>1000*cfg.rrBoundsSeconds(2))
    status = "computed_with_rr_range_flags";
end
end

function y = ratio(a,b)
y = NaN; if b>0, y=a/b; end
end
function y = avg(x)
y = NaN; if ~isempty(x), y=mean(x); end
end
function y = rmsValue(x)
y = NaN; if ~isempty(x), y=sqrt(mean(x.^2)); end
end

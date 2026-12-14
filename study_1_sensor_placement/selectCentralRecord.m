function rec=selectCentralRecord(rec,cfg)
% Apply one time slice to ECG and all three SCG axes together.
validateattributes(cfg.CentralSeconds,{'numeric'},{'scalar','real','positive'});
validateattributes(cfg.EdgeGuardSeconds,{'numeric'},{'scalar','finite','nonnegative'});
N=size(rec.filtered,1);
guard=ceil(cfg.EdgeGuardSeconds*rec.fs);
if isinf(cfg.CentralSeconds)
    count=N-2*guard;
else
    count=round(cfg.CentralSeconds*rec.fs);
end
assert(count>=round(cfg.WindowSeconds*rec.fs),'Central:Short','No complete interior window.');
assert(N>=count+2*guard,'Central:Short', ...
    '%s: insufficient duration for %.1f s central segment plus edge guards.',rec.name,cfg.CentralSeconds);
first=floor((N-count)/2)+1; last=first+count-1;
assert(first>guard&&N-last>=guard);
assert(size(rec.filtered,2)==1+3*numel(cfg.Sensor),'Central:Channels','Expected ECG + three axes per accelerometer.');
rec.metadata.centralSegment=struct('seconds',count/rec.fs,'startTime',rec.time(first), ...
    'lastSampleTime',rec.time(last),'removedStartSeconds',(first-1)/rec.fs, ...
    'removedEndSeconds',(N-last)/rec.fs,'edgeGuardSeconds',cfg.EdgeGuardSeconds);
rec.filtered=rec.filtered(first:last,:); rec.time=rec.time(first:last);
rec.duration=count/rec.fs;
% Label-only convention: no SCG transform, alignment or prediction uses ECG.
z=rec.filtered(:,1)-median(rec.filtered(:,1)); tails=prctile(z,[.5 99.5]);
rec.labelPolarity=1;
if abs(tails(1))>abs(tails(2)), rec.labelPolarity=-1; end
rec.metadata.labelPolarity=rec.labelPolarity;
rec.metadata.polarityRule="dominant_0.5_99.5_percentile_excursion_in_central_ECG";
rec.metadata.polarityTailRatio=max(abs(tails))/max(min(abs(tails)),eps);
end

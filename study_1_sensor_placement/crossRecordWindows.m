function [X,Y,startTimes,flat]=crossRecordWindows(rec,cfg)
L=round(cfg.Fs*cfg.WindowSeconds); hop=round(L*(1-cfg.Overlap));
assert(hop>0 && cfg.Overlap>=0 && cfg.Overlap<1);
starts=1:hop:(size(rec.filtered,1)-L+1);
X=cell(1,numel(starts)); Y=X; flat=false(numel(starts),size(rec.filtered,2));
for k=1:numel(starts)
    block=rec.filtered(starts(k):starts(k)+L-1,:);
    [block,flat(k,:)]=commonNormalizeWindow(block,rec.labelPolarity);
    X{k}=block(:,2:end)'; Y{k}=block(:,1)';
    assert(isequal(size(X{k}),[3*numel(cfg.Sensor),L]) && all(isfinite(block),'all'));
end
startTimes=rec.time(starts);
end

function [X,Y,startTimes,flat]=mixedWindows(rec,cfg)
assert(size(rec.filtered,2)==2,'Mixed:Input','ECG plus one real SCG channel required.');
L=round(cfg.Fs*cfg.WindowSeconds); hop=round(L*(1-cfg.Overlap));
starts=1:hop:(size(rec.filtered,1)-L+1); X=cell(1,numel(starts)); Y=X; flat=false(numel(starts),2);
for k=1:numel(starts)
 block=rec.filtered(starts(k)+(0:L-1),:);
 sigma=std(block(:,2)); scale=prctile(abs(block(:,1)-median(block(:,1))),99);
 flat(k,:)=[scale<=eps,sigma<=eps];
 assert(~any(flat(k,:))&&all(isfinite(block),'all'),'Mixed:Quality','Flat or invalid window.');
 X{k}=((block(:,2)-mean(block(:,2)))/sigma)';
 Y{k}=((block(:,1)-median(block(:,1)))*rec.labelPolarity/scale)';
 assert(isequal(size(X{k}),[1 1000])&&isequal(size(Y{k}),[1 1000]));
end
startTimes=rec.time(starts);
end

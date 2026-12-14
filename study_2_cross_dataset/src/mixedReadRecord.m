function rec=mixedReadRecord(dataset,name,cfg)
% One genuine dorsoventral signal per dataset. No repeated or invented axes.
dataset=string(dataset); name=string(name);
if dataset=="CEBS"
 headerFile=fullfile(cfg.CEBSRoot,name+".hea"); source=externalReadWFDB(headerFile);
 [found,index]=ismember(["I","II","SCG"],source.channelNames);
 assert(all(found)&&source.fs==5000,'Mixed:CEBS','Expected physical I, II, SCG at 5 kHz.');
 % Derive lead III from calibrated, simultaneous signals before normalization.
 ecg=source.samples(:,index(2))-source.samples(:,index(1));
 raw=[ecg,source.samples(:,index(3))];
 assert(all(isfinite(raw),'all'),'Mixed:CEBS','Missing samples: inspect before training.');
 [p,q]=rat(cfg.OriginalFs/source.fs,1e-8); oriented=resample(raw,p,q);
 oriented=oriented(400:end-400,:);
 filtered=filtfilt(maioranaFilterNumerator(cfg.FilterFile),1,oriented);
 filtered=resample(filtered,cfg.Fs,cfg.OriginalFs);
 rec=struct('dataset',dataset,'name',name,'file',source.file,'sourceFs',source.fs,'fs',cfg.Fs, ...
  'filtered',filtered,'time',399/800+(0:size(filtered,1)-1)'/cfg.Fs, ...
  'metadata',struct('ecgLead',"III=II-I after WFDB gain/baseline conversion", ...
  'SCG',"single published dorsoventral channel",'posture',"supine",'condition',"basal"), ...
  'axisTransform',1,'axisText',"CEBS: published dorsoventral channel; sign not optimized against ECG", ...
  'missingFraction',mean(~isfinite(raw),1));
else
 assert(any(dataset==["Multichannel","Kaisti"]));
 rec=readCrossDatasetRecord(dataset,name,cfg);
 % Select the real Z axis after the inherited orientation/filter operations.
 rec.filtered=rec.filtered(:,[1 4]);
 rec.metadata.selectedSCG="dorsoventral Z only; no ECG/GCG predictors";
 rec.missingFraction=rec.missingFraction([1 4]);
 rec=rmfield(rec,intersect(fieldnames(rec),{'raw','rawTime','oriented','orientedTime'}));
end
assert(~any((max(rec.filtered,[],1)-min(rec.filtered,[],1))<=eps),'Mixed:Flat','Flat signal.');
N=size(rec.filtered,1); count=round(cfg.CentralSeconds*cfg.Fs); guard=ceil(cfg.EdgeGuardSeconds*cfg.Fs);
assert(N>=count+2*guard,'Mixed:Short','Insufficient central 120 seconds and guards.');
first=floor((N-count)/2)+1; last=first+count-1;
rec.filtered=rec.filtered(first:last,:); rec.time=rec.time(first:last);
rec.metadata.centralSegment=struct('startSeconds',rec.time(1),'seconds',cfg.CentralSeconds);
z=rec.filtered(:,1)-median(rec.filtered(:,1)); tails=prctile(z,[.5 99.5]);
rec.labelPolarity=1; if abs(tails(1))>abs(tails(2)), rec.labelPolarity=-1; end
rec.duration=cfg.CentralSeconds;
end

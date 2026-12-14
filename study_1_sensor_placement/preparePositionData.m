function data=preparePositionData(root,cfg)
% One shared 48-channel preprocessing; singleton runs only select channel rows.
persistent cachedSignature cachedData;
names="sub"+string(cfg.IncludedSubjects(:))+".mat";
stamp=table();
for name=[names;"list.xlsx"]'
    file=fullfile(cfg.DatasetRoot,name); d=dir(file); assert(numel(d)==1,'Position:File','Missing %s',file);
    stamp=[stamp;table(name,d.bytes,d.datenum,'VariableNames',{'file','bytes','modified'})]; %#ok<AGROW>
end
code=struct();
for name=["readCrossDatasetRecord","commonNormalizeWindow","crossRecordWindows","selectCentralRecord","preparePositionData"]
    code.(name)=fileread(fullfile(root,name+".m"));
end
signature=struct('version',cfg.Version,'datasetRoot',cfg.DatasetRoot,'stamp',stamp, ...
    'names',names,'fs',cfg.Fs,'originalFs',cfg.OriginalFs,'window',cfg.WindowSeconds, ...
    'overlap',cfg.Overlap,'centralSeconds',cfg.CentralSeconds,'guard',cfg.EdgeGuardSeconds, ...
    'lead',cfg.FixedECGLead,'sampling',cfg.SamplingPolicy,'normalization',cfg.Normalization, ...
    'coefficients',maioranaFilterNumerator(cfg.FilterFile),'code',code);
if isequaln(signature,cachedSignature), data=cachedData; return; end
cache=fullfile(root,'data_cache','all16_preprocessed.mat');
if isfile(cache)
    old=load(cache,'signature');
    if isequaln(old.signature,signature), data=load(cache); cachedSignature=signature; cachedData=data; return; end
end
c=cfg; c.Sensor=1:16; X={}; Y={}; ids=[]; startTimes=[]; records=cell(1,9); manifest=table();
for s=1:9
    rec=selectCentralRecord(readCrossDatasetRecord("Multichannel",names(s),c),c);
    [x,y,times,flat]=crossRecordWindows(rec,c);
    assert(~any(flat,'all'),'Position:Flat','Flat channels in %s: inspect, do not silently exclude.',names(s));
    assert(max(rec.missingFraction)<=.01,'Position:Missing','Missing >1%% in %s; inspect before training.',names(s));
    X=[X,x]; Y=[Y,y]; ids=[ids,repmat(s,1,numel(y))]; startTimes=[startTimes,times(:)']; %#ok<AGROW>
    for sensor=1:16
        cols=1+3*(sensor-1)+(1:3); f=rec.metadata.centralSegment;
        manifest=[manifest;table(names(s),sensor,string(rec.metadata.physicalChannel(sensor)), ...
            rec.sourceFs,rec.metadata.matFs,rec.fs,rec.metadata.ecgLead,rec.metadata.recommendedECGLead, ...
            f.startTime,f.seconds,numel(y),rec.metadata.locxMm(sensor),rec.metadata.locyMm(sensor), ...
            max(rec.missingFraction([1 cols])),rec.labelPolarity, ...
            'VariableNames',{'subject','sensor','physicalChannel','sourceFs','MATfs','targetFs', ...
            'ECGlead','recommendedECGlead','startSeconds','durationSeconds','windows','xMm','yMm', ...
            'missingFraction','ECGpolarity'})]; %#ok<AGROW>
    end
    records{s}=rmfield(rec,{'raw','rawTime','oriented','orientedTime'});
    fprintf('Preprocessing %s: %d windows, 48 SCG channels; ECG kept separate.\n',names(s),numel(y));
end
data=struct('X',{X},'Y',{Y},'ids',ids,'names',names,'startTimes',startTimes, ...
    'records',{records},'manifest',manifest,'signature',signature);
assert(numel(X)==531&&all(cellfun(@(x)isequal(size(x),[48,1000]),X)));
qrsAuditWrite(cache,data); cachedSignature=signature; cachedData=data;
end

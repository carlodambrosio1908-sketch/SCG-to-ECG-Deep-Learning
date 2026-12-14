function [a,subjectRow,windowRows,blockRows,peakRows,rrRows] = qrsAuditAnalyzeCase(a,cfg)
% Detection is independent. Matching is evaluation, never prediction repair.
L=numel(a.Y{1}); N=numel(a.Y);
assert(all(cellfun(@numel,a.Y)==L));
[ownedFirst,ownedLast,starts]=qrsAuditOwnership(a.startTimes,L,a.fs);
a.windowStarts=starts; a.ownedFirst=ownedFirst; a.ownedLast=ownedLast;
a.referenceKey=qrsAuditHash(struct('dataset',a.dataset,'subject',a.subject, ...
    'fs',a.fs,'starts',a.startTimes,'reference',{a.Y}));
a.referenceCheck=referenceCheck(a,cfg);
a.referenceDetections=cell(1,N); a.predictionDetections=cell(1,N);
referenceLists=cell(1,N); predictionLists=cell(1,N);
y=[]; p=[]; referenceStatuses=strings(N,1); predictionStatuses=referenceStatuses;
for k=1:N
    rd=detectQrsRR(a.Y{k},a.fs,cfg.detector); pd=detectQrsRR(a.P{k},a.fs,cfg.detector);
    a.referenceDetections{k}=rd; a.predictionDetections{k}=pd;
    referenceStatuses(k)=rd.status; predictionStatuses(k)=pd.status;
    referenceLists{k}=rd.locations; predictionLists{k}=pd.locations;
    local=(ownedFirst(k):ownedLast(k))-starts(k)+1;
    y=[y,double(a.Y{k}(local))]; p=[p,double(a.P{k}(local))]; %#ok<AGROW>
end
[ref,a.referenceMerge]=qrsAuditMergeDetections(referenceLists,starts,L,cfg.contextMergeSeconds*a.fs);
[pred,a.predictionMerge]=qrsAuditMergeDetections(predictionLists,starts,L,cfg.contextMergeSeconds*a.fs);
a.automaticReferencePeaks=ref; a.predictionPeaks=pred;
[ref,a.reviewedWindows,a.annotationFile,a.referenceStatus]=qrsAuditLoadAnnotation(a,cfg);
a.referencePeaks=ref;
continuous=a.referenceCheck.continuousPeaks;
context=qrsAuditMetrics(continuous,a.automaticReferencePeaks,a.fs,50,cfg.detector);
a.referenceCheck.contextF1=context.f1;
a.referenceCheck.reviewRecommended=~isfinite(context.f1) || context.f1<.95 ...
    || any(referenceStatuses=="detector_error") || any(referenceStatuses=="flat_signal");
a.metrics50=qrsAuditMetrics(ref,pred,a.fs,50,cfg.detector);
a.metrics25=qrsAuditMetrics(ref,pred,a.fs,25,cfg.detector);
a.windowDiagnostics=cell(1,N); windowRows=table();
for k=1:N
    r=ref(ref>=ownedFirst(k)&ref<=ownedLast(k)); q=pred(pred>=ownedFirst(k)&pred<=ownedLast(k));
    d=qrsAuditMetrics(r,q,a.fs,50,cfg.detector); a.windowDiagnostics{k}=d;
    h=qrsAuditMetrics(double(a.referenceDetections{k}.locations), ...
        double(a.predictionDetections{k}.locations),a.fs,50,cfg.detector);
    row=table(k,a.startTimes(k),a.startTimes(1)+(ownedFirst(k)-1)/a.fs, ...
        a.startTimes(1)+(ownedLast(k)-1)/a.fs,d.tp,d.fp,d.fn,d.f1, ...
        waveR(a.Y{k},a.P{k}),sqrt(mean((a.Y{k}-a.P{k}).^2)), ...
        h.hrReference,h.hrPrediction,h.hrAbsoluteError,referenceStatuses(k),predictionStatuses(k), ...
        'VariableNames',{'window','startSeconds','ownedStartSeconds','ownedEndSeconds', ...
        'TP','FP','FN','ownedF1','waveformCorr','waveformRmse','windowHRReference', ...
        'windowHRPrediction','windowHRError','referenceDetectorStatus','predictionDetectorStatus'});
    windowRows=[windowRows;decorate(row,a)]; %#ok<AGROW>
end
% HR uses nonoverlapping fixed-duration blocks, not cherry-picked matched RR.
blockRows=table(); last=ownedLast(end); blockLength=round(cfg.hrBlockSeconds*a.fs);
for first=1:blockLength:last
    finish=min(first+blockLength-1,last);
    r=ref(ref>=first&ref<=finish); q=pred(pred>=first&pred<=finish);
    d=qrsAuditMetrics(r,q,a.fs,50,cfg.detector);
    if (finish-first+1)/a.fs<cfg.minimumBlockSeconds
        d.hrReference=NaN; d.hrPrediction=NaN; d.hrDifference=NaN;
        d.hrReferenceStatus="short_block"; d.hrPredictionStatus="short_block";
    end
    row=table(height(blockRows)+1,a.startTimes(1)+(first-1)/a.fs, ...
        a.startTimes(1)+(finish-1)/a.fs,(finish-first+1)/a.fs,numel(r),numel(q), ...
        d.hrReference,d.hrPrediction,d.hrDifference,abs(d.hrDifference), ...
        isfinite(d.hrDifference),d.hrReferenceStatus,d.hrPredictionStatus, ...
        d.referenceRROutOfRange,d.predictionRROutOfRange, ...
        'VariableNames',{'block','startSeconds','endSeconds','durationSeconds','referenceBeats', ...
        'predictionBeats','HRReference','HRPrediction','HRDifference','HRAbsoluteError', ...
        'validPair','referenceStatus','predictionStatus','referenceRangeFlags','predictionRangeFlags'});
    blockRows=[blockRows;decorate(row,a)]; %#ok<AGROW>
end
peakRows=peaksTable(a); rrRows=rrTable(a);
d=a.metrics50; e=a.metrics25; errors=blockRows.HRDifference;
row=table(N,numel(y)/a.fs,numel(ref),numel(pred),d.tp,d.fp,d.fn, ...
    d.sensitivity,d.precision,d.f1,e.f1,d.peakMaeMs,d.peakRmseMs,d.peakBiasMs, ...
    numel(d.rrErrorsMs),d.rrCoverage,d.rrMaeMs,d.rrRmseMs,d.rrBiasMs, ...
    mean(abs(errors),'omitnan'),sqrt(mean(errors.^2,'omitnan')),mean(errors,'omitnan'), ...
    sum(isfinite(errors)),height(blockRows),mean(isfinite(errors)), ...
    d.hrReference,d.hrPrediction,waveR(y,p),sqrt(mean((y-p).^2)), ...
    mean(windowRows.waveformCorr,'omitnan'),a.referenceStatus,context.f1, ...
    a.referenceCheck.reviewRecommended,a.selection,a.selectedEpoch, ...
    'VariableNames',{'windows','uniqueSeconds','referenceBeats','predictionBeats','TP','FP','FN', ...
    'sensitivity','precision','F1_50ms','F1_25ms','peakMaeMs','peakRmseMs','peakBiasMs', ...
    'matchedRR','rrCoverage','rrMaeMs','rrRmseMs','rrBiasMs','hrMaeBpm','hrRmseBpm','hrBiasBpm', ...
    'validHRBlocks','HRBlocks','hrCoverage','globalHRReference','globalHRPrediction', ...
    'uniqueSampleCorr','uniqueSampleRmse','windowCorrMean','referenceStatus','referenceContextF1', ...
    'reviewRecommended','checkpointRule','selectedEpoch'});
subjectRow=decorate(row,a); a.windowRows=windowRows; a.blockRows=blockRows;
a.subjectRow=subjectRow; a.peakRows=peakRows; a.rrRows=rrRows;
end

function check=referenceCheck(a,cfg)
persistent keys values;
if isempty(keys), keys=strings(0,1); values={}; end
key=a.referenceKey+"_"+qrsAuditHash(cfg.detector)+"_"+qrsAuditHash(a.modelCfg.Sensor);
idx=find(keys==key,1);
if ~isempty(idx), check=values{idx}; return; end
rec=positionReferenceRecord(a.modelCfg,a.subject);
[X,Y,times,flat]=crossRecordWindows(rec,a.modelCfg);
assert(~any(flat,'all') && all(cellfun(@(x)size(x,1)==3*numel(a.modelCfg.Sensor),X)));
assert(numel(Y)==numel(a.Y) && max(abs(times(:)-a.startTimes(:)))<1e-8);
for k=1:numel(Y)
    assert(max(abs(Y{k}-a.Y{k}))<1e-10,'QrsAudit:Rebuild','Reference/window provenance mismatch.');
end
assert(max(abs(diff(rec.time)-1/a.fs))<1e-8 && rec.fs==a.fs);
rd=detectQrsRR(rec.filtered(:,1),a.fs,cfg.detector);
peaks=round((rec.time(rd.locations)-a.startTimes(1))*a.fs)+1;
last=round((a.startTimes(end)-a.startTimes(1))*a.fs)+numel(a.Y{1});
peaks=peaks(peaks>=1 & peaks<=last);
check=struct('sourceFile',rec.file,'sourceFs',rec.sourceFs,'fs',rec.fs, ...
    'axisTransform',rec.axisTransform,'axisText',rec.axisText,'missingFraction',rec.missingFraction, ...
    'metadata',rec.metadata,'technicalChecksPassed',true,'instrumentalSynchronizationVerified',false, ...
    'continuousPeaks',peaks,'continuousStatus',rd.status,'contextF1',NaN,'reviewRecommended',false);
keys(end+1)=key; values{end+1}=check;
end

function t=peaksTable(a)
d=a.metrics50; nr=numel(a.referencePeaks); np=numel(a.predictionPeaks);
matchedRef=false(nr,1); matchedPred=false(np,1);
matchedRef(d.matches(:,1))=true; matchedPred(d.matches(:,2))=true;
t=table([repmat("reference",nr,1);repmat("prediction",np,1)], ...
    [a.referencePeaks;a.predictionPeaks], ...
    a.startTimes(1)+([a.referencePeaks;a.predictionPeaks]-1)/a.fs, ...
    [matchedRef;matchedPred], ...
    'VariableNames',{'signal','sample','timeSeconds','matched50ms'});
t=decorate(t,a);
end

function t=rrTable(a)
d=a.metrics50;
t=table((1:numel(d.rrErrorsMs))',d.rrReferenceMs,d.rrPredictionMs,d.rrErrorsMs, ...
    'VariableNames',{'pair','referenceRRMs','predictionRRMs','errorMs'});
t.referenceStartSample=a.referencePeaks(d.rrPairs(:,1));
t.referenceEndSample=a.referencePeaks(d.rrPairs(:,3));
t.predictionStartSample=a.predictionPeaks(d.rrPairs(:,2));
t.predictionEndSample=a.predictionPeaks(d.rrPairs(:,4));
t.referenceStartSeconds=a.startTimes(1)+(t.referenceStartSample-1)/a.fs;
t.referenceEndSeconds=a.startTimes(1)+(t.referenceEndSample-1)/a.fs;
t=decorate(t,a);
end

function t=decorate(t,a)
n=height(t);
t.protocol=repmat(a.protocol,n,1); t.dataset=repmat(a.dataset,n,1);
t.network=repmat(a.network,n,1); t.fold=repmat(a.fold,n,1); t.subject=repmat(a.subject,n,1);
end

function r=waveR(x,y)
x=double(x(:)); y=double(y(:)); r=NaN;
if numel(x)>1 && std(x)>eps && std(y)>eps, c=corrcoef(x,y); r=c(1,2); end
end

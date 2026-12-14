function [peaks,info]=qrsAuditMergeDetections(detections,starts,L,toleranceSamples)
% Fuse nearby estimates from DIFFERENT overlapping window contexts only.
% Representative comes from nearest window center, never from reference ECG.
times=[]; windows=[]; centers=starts(:)+(L-1)/2; total=0;
boundaries=floor((centers(1:end-1)+centers(2:end))/2);
ownedFirst=[starts(1);boundaries+1]; ownedLast=[boundaries;starts(end)+L-1];
for k=1:numel(detections)
    p=double(detections{k}(:))+starts(k)-1;
    assert(all(isfinite(p)) && all(p>=starts(k)) && all(p<=starts(k)+L-1));
    total=total+numel(p);
    % Use the owner's detections, plus a fixed narrow boundary guard only.
    % Other window interiors are alternate contexts, not additional beats.
    p=p(p>=ownedFirst(k)-toleranceSamples & p<=ownedLast(k)+toleranceSamples);
    times=[times;p]; windows=[windows;repmat(k,numel(p),1)]; %#ok<AGROW>
end
[times,order]=sort(times); windows=windows(order); peaks=[]; sources=[]; first=1;
while first<=numel(times)
    last=first;
    while last<numel(times) && times(last+1)-times(first)<=toleranceSamples ...
            && ~ismember(windows(last+1),windows(first:last))
        last=last+1;
    end
    group=first:last;
    [~,choice]=min(abs(times(group)-centers(windows(group))));
    index=group(choice); peaks(end+1,1)=times(index); sources(end+1,1)=windows(index); %#ok<AGROW>
    first=last+1;
end
assert(all(diff(peaks)>0),'QrsAudit:Merge','Ambiguous equal-time detections from the same window.');
info=struct('allWindowEstimates',total,'candidateEstimates',numel(times), ...
    'mergedEstimates',numel(times)-numel(peaks), ...
    'retainedEstimates',numel(peaks),'sourceWindow',sources,'toleranceSamples',toleranceSamples);
end

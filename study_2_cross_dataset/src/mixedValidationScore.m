function [score,subjects]=mixedValidationScore(net,data,subjectIds,cfg)
% Validation selection counts each subject and each overlapping sample once.
assert(all(subjectIds<=19),'Mixed:Leakage','External targets cannot select checkpoints.');
indices=find(ismember(data.ids,subjectIds));
P=predict(net,data.X(indices),'MiniBatchSize',cfg.BatchSize, ...
 'ExecutionEnvironment',char(cfg.ExecutionEnvironment));
subjects=table();
for s=subjectIds
 at=find(data.ids(indices)==s); times=data.startTimes(indices(at));
 [first,last,starts]=qrsAuditOwnership(times,1000,cfg.Fs); y=[]; p=[];
 for j=1:numel(at)
  local=(first(j):last(j))-starts(j)+1;
  assert(isequal(size(P{at(j)}),[1 1000]) && all(isfinite(P{at(j)})));
  y=[y,data.Y{indices(at(j))}(local)]; p=[p,P{at(j)}(local)]; %#ok<AGROW>
 end
 r=NaN; if std(p)>eps, c=corrcoef(y,p); r=c(1,2); end
 row=table(s,data.subjectDatasets(s),data.names(s),r,sqrt(mean((y-p).^2)), ...
  'VariableNames',{'subjectIndex','dataset','subject','correlation','normalizedRMSE'});
 subjects=[subjects;row]; %#ok<AGROW>
end
assert(height(subjects)==2 && all(ismember(["Multichannel","Kaisti"],subjects.dataset)));
r=subjects.correlation; r(~isfinite(r))=-1;
score=struct('correlation',mean(r),'normalizedRMSE',mean(subjects.normalizedRMSE));
end

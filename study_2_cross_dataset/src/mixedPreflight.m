function mixedPreflight(cfg,data)
plan=mixedCVPlan(cfg); source=mixedSourceData(data); rows=table();
for f=1:5
 [idx,q]=mixedTrainingIndices(source,plan(f),cfg);
 [again,~]=mixedTrainingIndices(source,plan(f),cfg); assert(isequal(idx,again));
 assert(sum(source.subjectDatasets(source.ids(idx))=="Multichannel")==q);
 assert(sum(source.subjectDatasets(source.ids(idx))=="Kaisti")==q);
 assert(~any(ismember(source.ids(idx),[plan(f).test,plan(f).validation])));
 for s=1:39
  role="external_test";
  if ismember(s,plan(f).train), role="train";
  elseif ismember(s,plan(f).validation), role="validation";
  elseif ismember(s,plan(f).test), role="source_test"; end
  used=sum(source.ids(idx)==s); windows=59;
  if role=="train", windows=used; end
  rows=[rows;table(f,data.subjectDatasets(s),data.names(s),role,windows, ...
   'VariableNames',{'fold','dataset','subject','role','windowsUsed'})]; %#ok<AGROW>
 end
end
assert(all(rows.role(rows.dataset=="CEBS")=="external_test"));
for s=1:19
 assert(sum(rows.subject==data.names(s) & rows.dataset==data.subjectDatasets(s) & rows.role=="source_test")==1);
end
assert(numel(data.X)==2301 && all(cellfun(@(x)isequal(size(x),[1 1000])&&all(isfinite(x)),data.X)));
assert(all(cellfun(@(x)isequal(size(x),[1 1000])&&all(isfinite(x)),data.Y)));
for network=["RNN1","RNN2","RNN3"]
 c=mixedThreeConfig(cfg.Root,network); layers=mixedLayers(network);
 assert(layers(1).InputSize==1 && c.CEBSRole=="external_test_only");
end
qrsAuditWrite(fullfile(cfg.Root,'manifests','subject_splits.csv'),rows);
gate=struct('passed',true,'signature',mixedCodeSignature(cfg),'subjects',39, ...
 'sourceSubjects',19,'externalSubjects',20,'windows',2301,'folds',5, ...
 'subjectLeakage',false,'externalCEBSInTraining',false,'inputChannels',1);
qrsAuditWrite(fullfile(cfg.Root,'verification','preflight.mat'),gate);
externalWriteJSON(fullfile(cfg.Root,'verification','preflight.json'),gate);
fprintf('PREFLIGHT PASS: 19 source subjects; 20 external CEBS; 5 subject-disjoint folds; balanced sources.\n');
end

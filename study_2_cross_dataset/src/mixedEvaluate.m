function mixedEvaluate(data,p,cfg,runRoot,modelFile)
saved=load(modelFile,'net','trainingComplete','signature','selectedEpoch','checkpointRule');
assert(saved.trainingComplete && saved.signature==mixedCodeSignature(cfg));
modelHash=externalFileHash(modelFile); directory=fullfile(fileparts(modelFile),'evaluation');
if ~isfolder(directory), mkdir(directory); end
for s=[p.test,p.external]
 file=fullfile(directory,data.subjectDatasets(s)+"_"+regexprep(data.names(s),'[^A-Za-z0-9_]','_')+".mat");
 if isfile(file)
  prior=load(file,'modelHash'); assert(prior.modelHash==modelHash); continue;
 end
 role="source_test"; if s>=20, role="external_test"; end
 mixedStatus(runRoot,struct('state',"evaluating",'network',cfg.Network,'fold',p.fold, ...
  'subject',data.names(s),'dataset',data.subjectDatasets(s),'role',role, ...
  'selectedEpoch',saved.selectedEpoch,'CEBSUsedForTraining',false));
 idx=find(data.ids==s); P=predict(saved.net,data.X(idx),'MiniBatchSize',cfg.BatchSize, ...
  'ExecutionEnvironment',char(cfg.ExecutionEnvironment));
 assert(all(cellfun(@(x)isequal(size(x),[1 1000])&&all(isfinite(x)),P)));
 c=cfg; c.RecordCacheFile=fullfile(cfg.Root,'data_cache',data.manifest.cache(s));
 a=struct('protocol',cfg.Version,'dataset',data.subjectDatasets(s),'network',cfg.Network, ...
  'fold',string(p.fold),'subject',data.names(s),'file',data.manifest.sourceFile(s),'fs',cfg.Fs, ...
  'Y',{data.Y(idx)},'P',{P},'startTimes',data.startTimes(idx),'modelCfg',c, ...
  'selection',saved.checkpointRule,'selectedEpoch',saved.selectedEpoch);
 [a,row]=qrsAuditAnalyzeCase(a,maioranaAuditConfig(c));
 y=[];
 for j=1:numel(a.Y)
  local=(a.ownedFirst(j):a.ownedLast(j))-a.windowStarts(j)+1;
  y=[y,a.Y{j}(local)]; %#ok<AGROW>
 end
 row.role=role; row.modelSHA256=modelHash;
 row.zeroBaselineRMSE=sqrt(mean(y.^2)); row.skillVsZero=1-row.uniqueSampleRmse.^2/mean(y.^2);
 a.subjectRow=row;
 qrsAuditWrite(file,struct('auditCase',a,'subjectRow',row,'modelHash',modelHash));
 fprintf('TEST %s fold %d %s %s | r %.4f F1_50 %.4f HR MAE %.3f coverage %.3f\n', ...
  cfg.Network,p.fold,data.subjectDatasets(s),data.names(s),row.uniqueSampleCorr,row.F1_50ms,row.hrMaeBpm,row.hrCoverage);
end
assert(externalFileHash(modelFile)==modelHash,'Mixed:Mutation','Frozen model changed during evaluation.');
mixedExportTestResults(fileparts(modelFile));
end

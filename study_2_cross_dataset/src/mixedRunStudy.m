function runRoot=mixedRunStudy(root,mode)
if nargin<2, mode="both"; end
assert(any(string(mode)==["both","test"]));
cfg=mixedSetup(root); gate=load(fullfile(root,'verification','preflight.mat'));
maxNumCompThreads(cfg.CPUThreads);
assert(gate.passed && gate.signature==mixedCodeSignature(cfg),'Mixed:Preflight', ...
 'Run run_00_verifica_dati after code/config changes.');
data=mixedLoadData(cfg); source=mixedSourceData(data); plan=mixedCVPlan(cfg);
runHash=qrsAuditHash(struct('signature',gate.signature,'data',data.manifest(:,1:6)));
runRoot=fullfile(cfg.OutputRoot,"run_"+extractBefore(runHash,13));
if ~isfolder(runRoot), mkdir(runRoot); end
lock=fullfile(runRoot,'RUNNING.lock');
if isfile(lock)
 prior=jsondecode(fileread(lock));
 if ispc
  [~,tasks]=system(sprintf('tasklist /FI "PID eq %d" /NH',prior.pid));
  assert(~contains(string(tasks),string(prior.pid)),'Mixed:Running','This run is already active.');
 end
end
externalWriteJSON(lock,struct('pid',feature('getpid'),'runRoot',string(runRoot)));
cleanup=onCleanup(@()releaseLock(lock)); %#ok<NASGU>
qrsAuditWrite(fullfile(root,'results','current_run.json'),jsonencode(struct('runRoot',string(runRoot),'signature',runHash)));
qrsAuditWrite(fullfile(runRoot,'run_manifest.mat'),struct('cfg',cfg,'plan',plan,'runHash',runHash,'subjects',data.manifest));
copyfile(fullfile(root,'manifests','subject_splits.csv'),fullfile(runRoot,'subject_splits.csv'));
mixedAggregate(runRoot);
try
 for f=cfg.Folds
  for network=["RNN1","RNN2","RNN3"]
   c=mixedThreeConfig(root,network);
   if mode=="test"
    modelFile=fullfile(runRoot,network,sprintf('fold_%02d',f),'trained_model.mat');
    assert(isfile(modelFile),'Mixed:MissingModel');
   else
    modelFile=mixedFit(source,plan(f),c,runRoot);
   end
   mixedEvaluate(data,plan(f),c,runRoot,modelFile);
   mixedAggregate(runRoot);
  end
 end
 metrics=readtable(fullfile(runRoot,'subject_metrics_all_folds.csv'),'TextType','string');
 assert(height(metrics)==357,'Mixed:IncompleteEvaluation','Expected 57 source OOF + 300 external CEBS cases.');
 models=dir(fullfile(runRoot,'RNN*','fold_*','trained_model.mat')); assert(numel(models)==15);
 mixedStatus(runRoot,struct('state',"complete",'models',15,'sourceOOFEvaluations',57, ...
  'CEBSEvaluations',300,'CEBSSubjects',20,'CEBSUsedForTraining',false));
 fprintf('STUDY COMPLETE: %s\n',runRoot);
catch err
 mixedStatus(runRoot,struct('state',"failed",'identifier',string(err.identifier), ...
  'message',string(err.message),'CEBSUsedForTraining',false));
 rethrow(err);
end
end
function releaseLock(file)
if isfile(file), delete(file); end
end

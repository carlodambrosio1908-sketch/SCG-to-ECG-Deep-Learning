function modelFile=mixedFit(source,p,cfg,runRoot)
assert(numel(source.names)==19 && ~any(source.subjectDatasets=="CEBS"));
directory=fullfile(runRoot,cfg.Network,sprintf('fold_%02d',p.fold));
if ~isfolder(directory), mkdir(directory); end
modelFile=fullfile(directory,'trained_model.mat'); [signature,runtimeCodeSignature]=mixedCodeSignature(cfg);
if isfile(modelFile)
 saved=load(modelFile,'trainingComplete','signature');
 assert(saved.trainingComplete && saved.signature==signature,'Mixed:ChangedModel');
 fprintf('REUSE completed %s fold %d\n',cfg.Network,p.fold); return;
end
% Partial Adam fits are never represented as exact optimizer-state resumption.
[attempt,~]=mixedNextAttemptDirectory(directory);
mkdir(fullfile(attempt,'epoch_checkpoints'));
[trainIndices,quota]=mixedTrainingIndices(source,p,cfg);
valIndices=find(ismember(source.ids,p.validation)); steps=numel(trainIndices)/cfg.BatchSize;
monitor=MixedTrainingMonitor(source,p,cfg,attempt,runRoot,steps);
qrsAuditWrite(fullfile(attempt,'training_manifest.mat'),struct('cfg',cfg,'plan',p, ...
 'signature',signature,'runtimeCodeSignature',runtimeCodeSignature,'trainIndices',trainIndices,'validationIndices',valIndices, ...
 'windowsPerSource',quota,'optimizerStateRestarted',false,'freshInitialization',true));
mixedStatus(runRoot,struct('state',"training",'network',cfg.Network,'fold',p.fold, ...
 'epoch',0,'epochs',cfg.Epochs,'trainingWindows',numel(trainIndices),'CEBSUsedForTraining',false));
rng(cfg.Seed+1000*p.fold+str2double(extractAfter(cfg.Network,"RNN")),'twister');
options=trainingOptions('adam','MaxEpochs',cfg.Epochs,'MiniBatchSize',cfg.BatchSize, ...
 'InitialLearnRate',cfg.LearningRate,'GradientThreshold',10,'Shuffle','every-epoch', ...
 'ExecutionEnvironment',char(cfg.ExecutionEnvironment),'Verbose',true,'VerboseFrequency',steps, ...
 'Plots','none','ValidationData',{source.X(valIndices),source.Y(valIndices)}, ...
 'ValidationFrequency',steps,'ValidationPatience',Inf,'OutputNetwork','last-iteration', ...
 'CheckpointPath',fullfile(attempt,'epoch_checkpoints'),'CheckpointFrequency',1, ...
 'CheckpointFrequencyUnit','epoch','OutputFcn',@(info)monitor.observe(info));
fprintf('TRAIN %s fold %d: %d source subjects, %d windows, %d updates/epoch, %d epochs; NO CEBS.\n', ...
 cfg.Network,p.fold,numel(p.train),numel(trainIndices),steps,cfg.Epochs);
[net,trainingInfo]=trainNetwork(source.X(trainIndices),source.Y(trainIndices),mixedLayers(cfg.Network),options);
monitor.drain();
try, monitor.visual.finish();
catch visualError, warning('Mixed:VisualExport','%s',visualError.message); end
qrsAuditWrite(fullfile(attempt,'last_model.mat'),struct('net',net,'trainingInfo',trainingInfo,'signature',signature));
assert(height(monitor.history)==cfg.Epochs && monitor.bestEpoch>=1,'Mixed:IncompleteFit', ...
 'Incomplete fit: no held-out evaluation is permitted.');
selected=load(fullfile(attempt,'best_validation_model.mat'));
try
 monitor.visual.showSelected(selected.net,selected.selectedEpoch);
 qrsAuditWrite(fullfile(attempt,'selected_validation_metrics.csv'), ...
  monitor.visual.history(monitor.visual.history.epoch==selected.selectedEpoch,:));
 qrsAuditWrite(fullfile(attempt,'validation_subject_metrics.csv'), ...
  monitor.visual.subjectHistory(monitor.visual.subjectHistory.selectedEpoch==selected.selectedEpoch,:));
catch visualError, warning('Mixed:VisualExport','%s',visualError.message); end
selected.trainingComplete=true; selected.signature=signature; selected.cfg=cfg;
selected.runtimeCodeSignature=runtimeCodeSignature;
selected.plan=p; selected.trainingInfo=trainingInfo; selected.history=monitor.history;
selected.checkpointRule="maximum source validation subject-mean Pearson; RMSE tie-break; earlier epoch tie-break";
selected.trainingSubjects=source.names(p.train); selected.validationSubjectNames=source.names(p.validation);
selected.attemptDirectory=string(attempt);
qrsAuditWrite(modelFile,selected);
qrsAuditWrite(fullfile(directory,'checkpoint_selection.csv'), ...
 table(selected.selectedEpoch,selected.validationScore.correlation,selected.validationScore.normalizedRMSE, ...
 'VariableNames',{'epoch','sourceValidationCorrelation','sourceValidationNormalizedRMSE'}));
fprintf('FROZEN %s fold %d: epoch %d selected using source validation ONLY.\n',cfg.Network,p.fold,selected.selectedEpoch);
end

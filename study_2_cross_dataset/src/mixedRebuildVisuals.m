function mixedRebuildVisuals(root,runRoot)
% Recover exports only from existing checkpoints/evaluations; zero Adam updates.
if nargin<2
 pointer=jsondecode(fileread(fullfile(root,'results','current_run.json')));
 runRoot=char(pointer.runRoot);
end
lock=fullfile(runRoot,'RUNNING.lock');
if isfile(lock)
 active=jsondecode(fileread(lock));
 [~,processes]=system(sprintf('tasklist /FI "PID eq %d" /NH',active.pid));
 assert(~contains(upper(string(processes)),"MATLAB"),'Mixed:ActiveFit', ...
  'Wait for the active fit before rebuilding its exports.');
end
saved=load(fullfile(root,'data_cache','prepared_data.mat'),'data'); source=mixedSourceData(saved.data);
assert(numel(source.names)==19 && numel(source.X)==19*59);
for s=1:19
 assert(externalFileHash(source.manifest.sourceFile(s))==source.manifest.sourceSHA256(s));
end
attempts=dir(fullfile(runRoot,'RNN*','fold_*','attempt_*')); attempts=attempts([attempts.isdir]);
modelFiles=dir(fullfile(runRoot,'RNN*','fold_*','trained_model.mat'));
hashes=strings(numel(modelFiles),1);
for k=1:numel(modelFiles), hashes(k)=externalFileHash(fullfile(modelFiles(k).folder,modelFiles(k).name)); end
totalFrames=0;
for k=1:numel(attempts)
 folder=fullfile(attempts(k).folder,attempts(k).name);
 file=fullfile(folder,'training_manifest.mat'); if ~isfile(file), continue; end
 manifest=load(file,'cfg','plan','trainIndices'); c=manifest.cfg; c.Root=root;
 maxNumCompThreads(2);
 native=dir(fullfile(folder,'epoch_checkpoints','net_checkpoint__*.mat')); if isempty(native), continue; end
 iterations=arrayfun(@(f)str2double(regexp(f.name,'(?<=net_checkpoint__)\d+','match','once')),native);
 [iterations,order]=sort(iterations); native=native(order); steps=numel(manifest.trainIndices)/c.BatchSize;
 visual=MixedVisualMonitor(source,manifest.plan,c,folder,manifest.trainIndices);
 for j=1:numel(native)
  epoch=round(iterations(j)/steps); checkpoint=fullfile(native(j).folder,native(j).name);
  model=load(checkpoint,'net');
  visual.record(model.net,epoch,[],[],checkpoint);
  totalFrames=totalFrames+1;
  fprintf('GIF RECOVERED %s fold %d epoch %d (no training)\n',c.Network,manifest.plan.fold,epoch);
 end
 visual.finish();
 frozen=fullfile(fileparts(folder),'trained_model.mat');
 if isfile(frozen)
  chosen=load(frozen,'net','selectedEpoch','attemptDirectory');
  if string(chosen.attemptDirectory)==string(folder), visual.showSelected(chosen.net,chosen.selectedEpoch); end
 end
 visual.close(); mixedVisualIndex(runRoot);
end
for k=1:numel(modelFiles)
 folder=modelFiles(k).folder; mixedExportTestResults(folder);
 assert(externalFileHash(fullfile(folder,modelFiles(k).name))==hashes(k));
 mixedVisualIndex(runRoot);
end
externalWriteJSON(fullfile(runRoot,'visual_rebuild_verification.json'),struct('passed',true, ...
 'framesRecovered',totalFrames,'frozenModelsUnchanged',numel(modelFiles), ...
 'optimizerUpdates',0,'trainingSourceSubjects',19,'CEBSInTrainingGIF',false));
fprintf('VISUAL EXPORT COMPLETE: %d checkpoint frames, zero optimizer updates.\n',totalFrames);
end

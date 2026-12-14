classdef MixedTrainingMonitor < handle
 properties
  data; plan; cfg; directory; runRoot; steps; bestCorrelation=-Inf;
  bestRMSE=Inf; bestEpoch=0; history=table(); seen=strings(0,1); timer; visual;
 end
 methods
  function this=MixedTrainingMonitor(data,plan,cfg,directory,runRoot,steps)
   this.data=data; this.plan=plan; this.cfg=cfg; this.directory=directory;
   this.runRoot=runRoot; this.steps=steps; this.timer=tic;
   [indices,~]=mixedTrainingIndices(data,plan,cfg);
   this.visual=MixedVisualMonitor(data,plan,cfg,directory,indices);
  end
  function stop=observe(this,info)
   stop=false;
   if toc(this.timer)>1 || string(info.State)=="done"
    this.timer=tic; this.drain();
   end
  end
  function drain(this)
   state=rng; cleanup=onCleanup(@()rng(state)); %#ok<NASGU>
   files=dir(fullfile(this.directory,'epoch_checkpoints','net_checkpoint__*.mat'));
   iterations=arrayfun(@(f)str2double(regexp(f.name,'(?<=net_checkpoint__)\d+','match','once')),files);
   [iterations,order]=sort(iterations); files=files(order);
   for k=1:numel(files)
    if ismember(string(files(k).name),this.seen), continue; end
    try, saved=load(fullfile(files(k).folder,files(k).name),'net'); catch, break; end
    epoch=round(iterations(k)/this.steps);
    assert(epoch==height(this.history)+1 && iterations(k)==epoch*this.steps,'Mixed:EpochOrder');
    [score,subjects]=mixedValidationScore(saved.net,this.data,this.plan.validation,this.cfg);
    row=table(epoch,iterations(k),score.correlation,score.normalizedRMSE, ...
     'VariableNames',{'epoch','iteration','validationCorrelation','validationNormalizedRMSE'});
    this.history=[this.history;row]; this.seen(end+1,1)=string(files(k).name);
    better=score.correlation>this.bestCorrelation || ...
     (score.correlation==this.bestCorrelation && score.normalizedRMSE<this.bestRMSE);
    if better
     this.bestCorrelation=score.correlation; this.bestRMSE=score.normalizedRMSE; this.bestEpoch=epoch;
     qrsAuditWrite(fullfile(this.directory,'best_validation_model.mat'), ...
      struct('net',saved.net,'selectedEpoch',epoch,'validationScore',score,'validationSubjects',subjects));
    end
    qrsAuditWrite(fullfile(this.directory,'validation_history.csv'),this.history);
    qrsAuditWrite(fullfile(this.directory,'best_validation_so_far.csv'),this.history(this.history.epoch==this.bestEpoch,:));
    qrsAuditWrite(fullfile(this.directory,sprintf('validation_epoch_%02d.csv',epoch)),subjects);
    try
     this.visual.record(saved.net,epoch,score,this.bestEpoch,fullfile(files(k).folder,files(k).name));
     mixedVisualIndex(this.runRoot);
    catch visualError
     qrsAuditWrite(fullfile(this.directory,'visual_export_error.txt'),string(getReport(visualError,'extended')));
     warning('Mixed:VisualExport','Checkpoint e metriche conservati. Export grafico: %s',visualError.message);
    end
    mixedStatus(this.runRoot,struct('state',"training",'network',this.cfg.Network, ...
     'fold',this.plan.fold,'epoch',epoch,'epochs',this.cfg.Epochs, ...
     'bestValidationEpoch',this.bestEpoch,'validationCorrelation',score.correlation, ...
     'CEBSUsedForTraining',false));
    fprintf('EPOCH %s fold %d: %d/%d | validation r=%.5f RMSE=%.5f | best epoch=%d\n', ...
     this.cfg.Network,this.plan.fold,epoch,this.cfg.Epochs,score.correlation,score.normalizedRMSE,this.bestEpoch);
   end
  end
 end
end

classdef MixedVisualMonitor < handle
 % Presentation only. No optimizer updates, checkpoint selection or test access.
 properties
  data; plan; cfg; directory; train; validation; previews; view;
  history=table(); subjectHistory=table(); frameManifest=table();
 end
 methods
  function this=MixedVisualMonitor(source,p,cfg,directory,trainIndices)
   assert(numel(source.names)==19 && ~any(source.subjectDatasets=="CEBS"));
   this.data=source; this.plan=p; this.cfg=cfg; this.directory=directory;
   this.train=trainIndices; this.validation=find(ismember(source.ids,p.validation));
   labels=strings(1,4); this.previews=zeros(1,4); j=0;
   for role=["TRAINING","VALIDATION"]
    allowed=this.train; if role=="VALIDATION", allowed=this.validation; end
    for dataset=["Multichannel","Kaisti"]
     candidates=allowed(source.subjectDatasets(source.ids(allowed))==dataset);
     s=min(source.ids(candidates)); candidates=candidates(source.ids(candidates)==s);
     target=mean([min(source.startTimes(source.ids==s)),max(source.startTimes(source.ids==s))]);
     [~,middle]=min(abs(source.startTimes(candidates)-target));
     j=j+1; this.previews(j)=candidates(middle);
     labels(j)=dataset+" | "+source.names(s)+" | "+role;
    end
   end
   this.view=networkLivePresentation("create",cfg.Network+" MISTO ACC03", ...
    "FOLD_"+compose('%02d',p.fold),3,labels,cfg.Epochs,directory);
  end
  function record(this,net,epoch,score,bestEpoch,checkpointFile)
   state=rng; restore=onCleanup(@()rng(state)); %#ok<NASGU>
   assert(epoch==height(this.history)+1);
   T=predict(net,this.data.X(this.train),'MiniBatchSize',this.cfg.BatchSize,'ExecutionEnvironment','cpu');
   V=predict(net,this.data.X(this.validation),'MiniBatchSize',this.cfg.BatchSize,'ExecutionEnvironment','cpu');
   train=mixedVisualWaveMetrics(this.data.Y(this.train),T,this.data.ids(this.train), ...
    this.data.startTimes(this.train),this.cfg.Fs);
   rows=table();
   for s=this.plan.validation
    at=find(this.data.ids(this.validation)==s); idx=this.validation(at);
    c=this.cfg; c.RecordCacheFile=fullfile(c.Root,'data_cache',this.data.manifest.cache(s));
    a=struct('protocol',c.Version,'dataset',this.data.subjectDatasets(s),'network',c.Network, ...
     'fold',string(this.plan.fold),'subject',this.data.names(s),'file',this.data.manifest.sourceFile(s), ...
     'fs',c.Fs,'Y',{this.data.Y(idx)},'P',{V(at)},'startTimes',this.data.startTimes(idx), ...
     'modelCfg',c,'selection',"source_validation_observation_only",'selectedEpoch',epoch);
    [~,one]=qrsAuditAnalyzeCase(a,maioranaAuditConfig(c)); rows=[rows;one]; %#ok<AGROW>
   end
   observed=rows.uniqueSampleCorr; observed(~isfinite(observed))=-1;
   if isempty(score)
    score=struct('correlation',mean(observed),'normalizedRMSE',mean(rows.uniqueSampleRmse));
   else
    assert(abs(mean(observed)-score.correlation)<1e-5,'Mixed:VisualParity');
   end
   row=table(epoch,score.correlation,score.normalizedRMSE,mean(rows.hrMaeBpm,'omitnan'), ...
    train.correlation,train.normalizedRMSE,sum(rows.validHRBlocks),sum(rows.HRBlocks), ...
    mean(rows.F1_50ms,'omitnan'),mean(rows.rrRmseMs,'omitnan'), ...
    'VariableNames',{'epoch','testCorrMean','testRmseMean','testHrErrorMeanBpm', ...
    'trainCorrMean','trainRmseMean','hrValid','validationWindows','qrsF1','rrRmseMs'});
   this.history=[this.history;row]; this.subjectHistory=[this.subjectHistory;rows];
   if isempty(bestEpoch)
    ranked=sortrows(this.history,{'testCorrMean','testRmseMean','epoch'},{'descend','ascend','ascend'});
    bestEpoch=ranked.epoch(1);
   end
   qrsAuditWrite(fullfile(this.directory,'live_metrics.csv'),this.history);
   qrsAuditWrite(fullfile(this.directory,'live_validation_subject_history.csv'),this.subjectHistory);
   P=cell(1,4);
   for j=1:4
    at=find(this.train==this.previews(j),1);
    if isempty(at), at=find(this.validation==this.previews(j),1); P{j}=V{at};
    else, P{j}=T{at}; end
   end
   stage=sprintf('Checkpoint reale | best VAL epoca %d | TRAIN r %.3f | CEBS escluso',bestEpoch,train.correlation);
   networkLivePresentation("update",this.view,this.data.Y(this.previews),P,this.history,epoch,stage,row);
   fig=findall(groot,'Type','figure','Tag',this.view.tag); axes=findall(fig(1),'Type','axes');
   for ax=axes'
    if string(ax.Title.String)=="Correlazione"
     hold(ax,'on'); plot(ax,this.history.epoch,this.history.trainCorrMean,'--','Color',[.1 .15 .2]);
     legend(ax,{'Validation','Training'},'Location','southwest');
    elseif string(ax.Title.String)=="RMSE"
     hold(ax,'on'); plot(ax,this.history.epoch,this.history.trainRmseMean,'--','Color',[.1 .15 .2]);
    end
   end
   networkLivePresentation("frame",this.view,epoch,1,.35);
   native=string(checkpointFile); hash=externalFileHash(native);
   this.frameManifest=[this.frameManifest;table(epoch,native,hash, ...
    'VariableNames',{'epoch','checkpointFile','checkpointSHA256'})];
   qrsAuditWrite(fullfile(this.directory,'gif_frame_manifest.csv'),this.frameManifest);
  end
  function finish(this)
   networkLivePresentation("final",this.view);
   networkLivePresentation("rebuildGif",this.view);
  end
  function showSelected(this,net,selectedEpoch)
   P=predict(net,this.data.X(this.previews),'MiniBatchSize',this.cfg.BatchSize,'ExecutionEnvironment','cpu');
   row=this.history(this.history.epoch==selectedEpoch,:);
   stage=sprintf('TRAIN completato | checkpoint selezionato dalla sola VAL: epoca %d | CEBS escluso',selectedEpoch);
   networkLivePresentation("update",this.view,this.data.Y(this.previews),P,this.history,this.cfg.Epochs,stage,row);
   fig=findall(groot,'Type','figure','Tag',this.view.tag); axes=findall(fig(1),'Type','axes');
   for ax=axes'
    if string(ax.Title.String)=="Correlazione"
     hold(ax,'on'); plot(ax,this.history.epoch,this.history.trainCorrMean,'--','Color',[.1 .15 .2]);
     legend(ax,{'Validation','Training'},'Location','southwest');
    elseif string(ax.Title.String)=="RMSE"
     hold(ax,'on'); plot(ax,this.history.epoch,this.history.trainRmseMean,'--','Color',[.1 .15 .2]);
    end
   end
   networkLivePresentation("final",this.view);
   copyfile(fullfile(this.directory,'live_preview_final.png'),fullfile(this.directory,'live_preview_selected.png'));
  end
  function close(this)
   fig=findall(groot,'Type','figure','Tag',this.view.tag);
   if ~isempty(fig), close(fig); end
  end
 end
end

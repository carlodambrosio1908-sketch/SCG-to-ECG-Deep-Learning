function report=verifyPositionNoTraining(root)
% Separate graphics/metric/control checks; never calls trainNetwork.
if nargin<1, root=fileparts(mfilename('fullpath')); end
report=positionPreflight(root,false); cfg=positionConfig(root,'RNN1',2);
data=selectPositionData(preparePositionData(root,cfg),2); plan=positionPlan(data.names,cfg); p=plan(1);
folder=fullfile(root,'verification','NO_FIT_live_preview');
checkpoints=fullfile(folder,'epoch_checkpoints'); if ~isfolder(checkpoints), mkdir(checkpoints); end
train=find(ismember(data.ids,p.train)); val=find(ismember(data.ids,p.validation));
preview=[train(1),train(60),val(1),val(30)];
labels=[data.names(data.ids(preview(1))),data.names(data.ids(preview(2))), ...
    data.names(data.ids(preview(3))),data.names(data.ids(preview(4)))];
labels=labels(:)'+" | CONTROLLO TECNICO NON ADDESTRATO";
cfg.Epochs=1; cfg.ShowNativeProgress=false;
view=networkLivePresentation("create","CONTROLLO_TECNICO_NON_ADDESTRATO","NO_FIT",2,labels,1,folder);
monitor=IntraRNNMonitor(data,train,val,preview,cfg,"NO_FIT",view,folder);
[options,steps]=positionTrainingOptions(cfg,data,train,val,checkpoints,monitor); %#ok<ASGLU>
assert(options.MiniBatchSize==4&&options.MaxEpochs==1&&steps==floor(numel(train)/4));
rng(7,'twister'); net=positionUntrainedNetwork(intraNetworkLayers('RNN1',3));
file=fullfile(checkpoints,sprintf('net_checkpoint__%d__NO_FIT.mat',steps));
qrsAuditWrite(file,struct('net',net)); monitor.drain();
assert(height(monitor.history)==1);
networkLivePresentation("final",view);
assert(isfile(fullfile(folder,'training_live.gif'))&&isfile(fullfile(folder,'live_preview_final.png')));
% Actual browser callbacks: last sensor, last subject, last window and axes.
fig=browseIntraSignals(positionConfig(root)); controls=getappdata(fig,'controls');
set(controls.dataset,'Value',16); callback=get(controls.dataset,'Callback'); callback(controls.dataset,[]);
set(controls.subject,'Value',9); callback=get(controls.subject,'Callback'); callback(controls.subject,[]);
set(controls.channel,'Value',4); set(controls.slider,'Value',59);
callback=get(controls.slider,'Callback'); callback(controls.slider,[]);
assert(getappdata(fig,'windowIndex')==59);
window=getappdata(fig,'normalizedWindow'); assert(isequal(size(window),[1000 4]));
qrsAuditSaveFigure(fig,fullfile(root,'verification','preprocessing_ACC16_sub13_window59'));
set(controls.mode,'Value',2); callback=get(controls.mode,'Callback'); callback(controls.mode,[]);
qrsAuditSaveFigure(fig,fullfile(root,'verification','axes_ACC16_sub13'));
positionAggregate(root,false); empty=browsePositionResults(root); close(empty);
report.liveGifVerified=true; report.browserCallbacksVerified=true; report.optimizerUpdates=0;
% Tolerances and checkpoint ordering are checked independently of any network.
a=(1000:250:5000)'; settings=rrHrSettings();
d25=qrsAuditMetrics(a,a+10,250,25,settings); d50=qrsAuditMetrics(a,a+10,250,50,settings);
assert(d25.tp==0&&d50.tp==numel(a)&&d50.rrRmseMs==0);
history=table((1:3)',[.5;.6;.6],[.1;.1;.1], ...
    'VariableNames',{'epoch','testCorrMean','testRmseMean'});
best=selectSourceCheckpoint(history); assert(best.epoch==2);
report.matchingToleranceVerified=true; report.checkpointOrderingVerified=true;
qrsAuditWrite(fullfile(root,'verification','NO_FIT_verification.mat'),report);
fprintf('NO-FIT PASS: live, GIF, browser callbacks, native-checkpoint reading. Optimizer updates: 0.\n');
end

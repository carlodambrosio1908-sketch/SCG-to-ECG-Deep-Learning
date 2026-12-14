function report=positionPreflight(root,openBrowser)
% Technical tests only: assemble/predict do not update any weight.
if nargin<1, root=fileparts(mfilename('fullpath')); end
if nargin<2, openBrowser=true; end
addpath(root,'-begin'); cfg=positionConfig(root); data=preparePositionData(root,cfg);
folder=fullfile(root,'verification'); if ~isfolder(folder), mkdir(folder); end
plan=positionPlan(data.names,cfg); split=positionSplitTable(plan,data.names);
assert(height(split)==45&&height(data.manifest)==144);
assert(numel(data.X)==531&&all(cellfun(@(x)isequal(size(x),[48 1000]),data.X)));
maxMean=0; maxStdError=0; maxTargetMedian=0; maxTargetScaleError=0;
for k=1:numel(data.X)
    maxMean=max(maxMean,max(abs(mean(data.X{k},2))));
    maxStdError=max(maxStdError,max(abs(std(data.X{k},0,2)-1)));
    maxTargetMedian=max(maxTargetMedian,abs(median(data.Y{k})));
    maxTargetScaleError=max(maxTargetScaleError,abs(prctile(abs(data.Y{k}),99)-1));
end
assert(maxMean<1e-9&&maxStdError<1e-9&&maxTargetMedian<1e-9&&maxTargetScaleError<1e-9);
sets=[{1:16},num2cell(1:16)]; signatures=struct(); parameters=table(); shapes=table();
for network=["RNN1","RNN2","RNN3"]
    assert(isequaln(intraNetworkLayers(network,3),baseline.intraNetworkLayers(network,3)), ...
        'Position:Architecture','Architecture differs from the working source.');
    for c=1:numel(sets)
        cfg=positionConfig(root,network,sets{c}); selected=selectPositionData(data,cfg.Sensor);
        assert(isequal(selected.Y,data.Y)&&isequal(selected.ids,data.ids)&&isequal(selected.startTimes,data.startTimes));
        assert(isequal(positionPlan(data.names,cfg),plan));
        signatures.(network).(cfg.ConfigName)=positionSignature(root,cfg,data,plan);
        parameters=[parameters;table(network,cfg.ConfigName,cfg.InputChannels,cfg.Epochs,cfg.BatchSize, ...
            cfg.LearningRate,cfg.Optimizer,cfg.LearnRateDropPeriod,cfg.LearnRateDropFactor,cfg.GradientThreshold, ...
            'VariableNames',{'network','configuration','inputChannels','epochs','batchSize','learningRate', ...
            'optimizer','LRDropPeriod','LRDropFactor','gradientThreshold'})]; %#ok<AGROW>
        if c<=2
            rng(cfg.Seed,'twister'); net=positionUntrainedNetwork(intraNetworkLayers(network,cfg.InputChannels));
            prediction=predict(net,selected.X(1:2),'MiniBatchSize',cfg.BatchSize,'ExecutionEnvironment','cpu');
            assert(iscell(prediction)&&all(cellfun(@(p)isequal(size(p),[1 1000])&&all(isfinite(p)),prediction)));
            shapes=[shapes;table(network,cfg.InputChannels,1000,true, ...
                'VariableNames',{'network','inputChannels','samples','untrainedPredictFinite'})]; %#ok<AGROW>
        end
    end
end
cfg=positionConfig(root,'RNN1',2); part=selectPositionData(data,2);
assert(isequal(part.channelRows,4:6));
% Positive control of the evaluator, not a fitted reconstruction.
[~,~,identity]=evaluateMaioranaWindows(part.Y,part.Y,part.ids,part.names,part.startTimes,cfg,"TECHNICAL_IDENTITY_NO_FIT",0);
assert(all(abs(identity.uniqueSampleCorr-1)<1e-10)&&all(identity.uniqueSampleRmse==0));
assert(all(identity.F1_50ms==1)&&all(identity.F1_25ms==1));
assert(all(identity.hrMaeBpm(isfinite(identity.hrMaeBpm))==0));
safeStudyTable(identity,fullfile(folder,'TECHNICAL_identity_control_NOT_TRAINING.csv'));
safeStudyTable(data.manifest,fullfile(folder,'preprocessing_manifest_144_sensor_subjects.csv'));
safeStudyTable(split,fullfile(folder,'subject_split_5fold.csv'));
safeStudyTable(parameters,fullfile(folder,'training_parameters_51_configs.csv'));
safeStudyTable(shapes,fullfile(folder,'TECHNICAL_untrained_forward_shapes.csv'));
report=struct('passed',true,'trainingExecuted',false,'subjects',9,'sensorSubjectPairs',144, ...
    'windows',531,'folds',5,'potentialTrainingRuns',255,'normalizationMaxMean',maxMean, ...
    'normalizationMaxStdError',maxStdError,'targetMaxMedian',maxTargetMedian, ...
    'targetMaxScaleError',maxTargetScaleError,'shapes',shapes,'split',split,'created',string(datetime('now')));
qrsAuditWrite(fullfile(folder,'preflight_report.mat'),report);
qrsAuditWrite(fullfile(folder,'preflight_gate.mat'),struct('passed',true,'signatures',signatures));
fprintf('Preflight PASS: 9 subjects, 144 sensor/subject pairs, 531 windows; NO TRAINING.\n');
disp(split);
if openBrowser, browseIntraSignals(cfg); end
end

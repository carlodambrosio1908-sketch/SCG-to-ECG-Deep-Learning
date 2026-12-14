function files=runPositionStudy(root,network,mode)
% Validation selects the checkpoint; test subjects are evaluated afterwards.
if nargin<1, root=fileparts(mfilename('fullpath')); end
if nargin<2, network="RNN1"; end
if nargin<3, mode="all16"; end
addpath(root,'-begin'); cfg=positionConfig(root,network); shared=preparePositionData(root,cfg);
plan=positionPlan(shared.names,cfg); assert(cfg.Optimizer=="adam"&&cfg.EvaluateOuterTest);
sets={1:16};
if mode=="singles", sets=num2cell(1:16);
elseif mode=="both", sets=[{1:16},num2cell(1:16)];
else, assert(mode=="all16"); end
files=strings(0,1);
for c=1:numel(sets)
    cfg=positionConfig(root,network,sets{c}); data=selectPositionData(shared,cfg.Sensor);
    signature=positionSignature(root,cfg,shared,plan);
    gateFile=fullfile(root,'verification','preflight_gate.mat');
    assert(isfile(gateFile),'Position:Preflight','Eseguire prima run_00_preflight_browser.m.');
    gate=load(gateFile);
    assert(gate.passed&&isequaln(gate.signatures.(network).(cfg.ConfigName),signature), ...
        'Position:Preflight','Codice/dati/parametri cambiati: ripetere run_00_preflight_browser.m.');
    if ~isfolder(cfg.OutputRoot), mkdir(cfg.OutputRoot); end
    safeStudyTable(shared.manifest(ismember(shared.manifest.sensor,cfg.Sensor),:),fullfile(cfg.OutputRoot,'preprocessing_manifest.csv'));
    safeStudyTable(positionSplitTable(plan,data.names),fullfile(cfg.OutputRoot,'subject_split.csv'));
    qrsAuditWrite(fullfile(cfg.OutputRoot,'parameters.mat'),struct('cfg',cfg));
    for f=cfg.Folds
        p=plan(f); train=find(ismember(data.ids,p.train)); val=find(ismember(data.ids,p.validation));
        test=find(ismember(data.ids,p.test));
        assert(numel(train)==59*numel(p.train)&&numel(val)==59&&numel(test)==59*numel(p.test));
        tag=string(sprintf('FOLD_%02d',f)); directory=fullfile(cfg.OutputRoot,tag);
        if ~isfolder(directory), mkdir(directory); end
        attempts=dir(fullfile(directory,'attempt_*')); attempts=attempts([attempts.isdir]);
        [~,order]=sort(string({attempts.name})); attempts=attempts(order);
        done=false; attempt=""; trained=[];
        for j=numel(attempts):-1:1
            folder=fullfile(attempts(j).folder,attempts(j).name);
            resultFile=fullfile(folder,'result.mat');
            if isfile(resultFile)
                try
                    old=load(resultFile,'trainingComplete','outerTestEvaluated','signature');
                    if old.trainingComplete&&old.outerTestEvaluated&&isequaln(old.signature,signature)
                        files(end+1)=resultFile; done=true; break; %#ok<AGROW>
                    end
                catch error, warning('Position:Recovery','File conservato, non riutilizzato: %s',error.message);
                end
            end
            model=fullfile(folder,'trained_model.mat');
            if isempty(trained)&&isfile(model)
                try
                    saved=load(model);
                    if saved.trainingComplete&&isequaln(saved.signature,signature)
                        trained=saved; attempt=string(folder);
                    end
                catch error, warning('Position:Recovery','Modello conservato, non riutilizzato: %s',error.message);
                end
            end
            manifestFile=fullfile(folder,'run_manifest.mat');
            native=dir(fullfile(folder,'epoch_checkpoints','net_checkpoint__*.mat'));
            if isempty(trained)&&isfile(manifestFile)&&numel(native)==cfg.Epochs
                try
                    manifest=load(manifestFile,'signature');
                    if isequaln(manifest.signature,signature)
                        iterations=arrayfun(@(d)str2double(regexp(d.name,'(?<=net_checkpoint__)\d+','match','once')),native);
                        [~,last]=max(iterations); saved=load(fullfile(native(last).folder,native(last).name),'net');
                        trained=struct('trainingComplete',true,'signature',signature,'net',saved.net, ...
                            'trainingInfo',struct('recoveredCompleteNativeCheckpoints',true), ...
                            'history',table(),'outerTestEvaluated',false);
                        attempt=string(folder);
                    end
                catch error, warning('Position:Recovery','Checkpoint conservati: %s',error.message);
                end
            end
        end
        if done, fprintf('%s %s %s gia completo: nessun nuovo training.\n',network,cfg.ConfigName,tag); continue; end
        if isempty(trained)
            ids=arrayfun(@(d)str2double(extractAfter(string(d.name),'attempt_')),attempts);
            attempt=fullfile(directory,sprintf('attempt_%03d',max([0;ids(:)])+1));
            checkpoints=fullfile(attempt,'epoch_checkpoints'); mkdir(checkpoints);
            qrsAuditWrite(fullfile(attempt,'run_manifest.mat'),struct('signature',signature,'cfg',cfg,'split',p));
        else
            checkpoints=fullfile(attempt,'epoch_checkpoints');
            fprintf('Ripresa valutazione da modello completo: %s\n',attempt);
        end
        [preview,labels]=previewSelection(data,p,train,val);
        rng(cfg.Seed+f,'twister'); state=rng;
        view=networkLivePresentation("create",network+"_POSIZIONE_"+cfg.ConfigName,tag,cfg.Sensor,labels,cfg.Epochs,attempt);
        networkLivePresentation("update",view,data.Y(preview),repmat({nan(1,1000)},1,4), ...
            table(),0,"TRAIN sopra / VALIDATION sotto; test mai mostrato durante il training"); rng(state);
        monitor=IntraRNNMonitor(data,train,val,preview,cfg,tag,view,attempt);
        [options,steps]=positionTrainingOptions(cfg,data,train,val,checkpoints,monitor);
        fprintf('\n%s %s %s | %d train / %d validation / %d test windows.\n',network,cfg.ConfigName,tag,numel(train),numel(val),numel(test));
        fprintf('Input %dx1000 (solo SCG); %d aggiornamenti/epoca; %d totali.\n',cfg.InputChannels,steps,steps*cfg.Epochs);
        fprintf('TRAIN %s | VAL %s | TEST %s\n',strjoin(data.names(p.train),','),strjoin(data.names(p.validation),','),strjoin(data.names(p.test),','));
        if isempty(trained)
            layers=intraNetworkLayers(network,cfg.InputChannels);
            qrsAuditWrite(fullfile(attempt,'architecture.mat'),struct('layers',layers));
            [net,info]=trainNetwork(data.X(train),data.Y(train),layers,options);
            native=dir(fullfile(checkpoints,'net_checkpoint__*.mat'));
            complete=numel(native)==cfg.Epochs;
            trained=struct('trainingComplete',complete,'signature',signature,'net',net, ...
                'trainingInfo',info,'history',monitor.history,'outerTestEvaluated',false);
            qrsAuditWrite(fullfile(attempt,'trained_model.mat'),trained);
        end
        monitor.drain(); trained.history=monitor.history;
        qrsAuditWrite(fullfile(attempt,'trained_model.mat'),trained);
        assert(trained.trainingComplete&&height(monitor.history)==cfg.Epochs,'Position:Interrupted', ...
            'Run incompleto conservato. Il rilancio usa un nuovo tentativo; Adam non viene riavviato ogni epoca.');
        best=selectSourceCheckpoint(monitor.history); selected=best.epoch;
        native=dir(fullfile(checkpoints,'net_checkpoint__*.mat'));
        iterations=arrayfun(@(d)str2double(regexp(d.name,'(?<=net_checkpoint__)\d+','match','once')),native);
        k=find(iterations==selected*steps,1); assert(~isempty(k),'Position:Checkpoint','Checkpoint selezionato mancante.');
        saved=load(fullfile(native(k).folder,native(k).name),'net'); net=saved.net;
        payload=trained; payload.net=net; payload.selectedEpoch=selected; payload.checkpointRule=cfg.CheckpointRule;
        payload.attemptDirectory=string(attempt); payload.cfg=cfg; payload.split=p;
        [row,P,cases,subjects]=monitor.measure(net,selected);
        [cases,subjects]=decorate(cases,subjects,cfg,"validation_"+cfg.CheckpointRule);
        payload.validationCases=cases; payload.validationSubjectMetrics=subjects; payload.selectedMetrics=row;
        safeStudyTable(best,fullfile(attempt,'checkpoint_selection.csv'));
        safeStudyTable(subjects,fullfile(attempt,'validation_subject_metrics.csv'));
        safeStudyTable(row,fullfile(attempt,'selected_validation_metrics.csv'));
        qrsAuditWrite(fullfile(attempt,'selected_model.mat'),payload);
        monitor.render(P,row,cfg.Epochs,"Checkpoint selezionato dalla sola validation: epoca "+selected);
        networkLivePresentation("final",view);
        prediction=predict(net,data.X(test),'MiniBatchSize',cfg.BatchSize);
        [testMetrics,cases,subjects]=evaluateMaioranaWindows(data.Y(test),prediction, ...
            data.ids(test),data.names,data.startTimes(test),cfg,tag,selected);
        [cases,subjects]=decorate(cases,subjects,cfg,"held_out_subject_test_after_"+cfg.CheckpointRule);
        payload.outerTestEvaluated=true; payload.testMetrics=testMetrics;
        payload.cases=cases; payload.subjectMetrics=subjects;
        safeStudyTable(subjects,fullfile(attempt,'test_subject_metrics.csv'));
        for field={'windowRows','blockRows','peakRows','rrRows'}
            rows=table(); for j=1:numel(cases), rows=[rows;cases(j).(field{1})]; end %#ok<AGROW>
            safeStudyTable(rows,fullfile(attempt,"test_"+field{1}+".csv"));
        end
        audit=struct('cfg',maioranaAuditConfig(cfg),'cases',[payload.validationCases,cases]);
        qrsAuditWrite(fullfile(attempt,'audit_results.mat'),struct('audit',audit));
        savePositionPreview(cases,attempt,network+" "+cfg.ConfigName);
        qrsAuditWrite(fullfile(attempt,'result.mat'),payload);
        files(end+1)=fullfile(attempt,'result.mat'); %#ok<AGROW>
        positionAggregate(root,false);
    end
end
positionAggregate(root,false);
end

function [preview,labels]=previewSelection(data,p,train,val)
preview=zeros(1,4); labels=strings(1,4);
for j=1:2
    group=train(data.ids(train)==p.train(j)); preview(j)=group(ceil(numel(group)/2));
    labels(j)=data.names(p.train(j))+" | TRAINING";
    preview(j+2)=val(max(1,round(numel(val)*j/3)));
    labels(j+2)=data.names(p.validation)+" | VALIDATION";
end
end

function [cases,subjects]=decorate(cases,subjects,cfg,selection)
for k=1:numel(cases)
    cases(k).network=cfg.NetworkLabel; cases(k).protocol=cfg.ConfigName; cases(k).selection=selection;
    for field={'subjectRow','windowRows','blockRows','peakRows','rrRows'}
        t=cases(k).(field{1}); t.network(:)=cfg.NetworkLabel; t.protocol(:)=cfg.ConfigName;
        if ismember('checkpointRule',t.Properties.VariableNames), t.checkpointRule(:)=selection; end
        cases(k).(field{1})=t;
    end
end
subjects.network(:)=cfg.NetworkLabel; subjects.protocol(:)=cfg.ConfigName; subjects.checkpointRule(:)=selection;
end

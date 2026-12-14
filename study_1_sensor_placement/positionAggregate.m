function summary=positionAggregate(root,showTable)
if nargin<2, showTable=true; end
cfg=positionConfig(root); shared=preparePositionData(root,cfg); plan=positionPlan(shared.names,cfg);
allSubjects=table(); folds=table(); summary=table();
metrics=["uniqueSampleCorr","uniqueSampleRmse","F1_25ms","F1_50ms","sensitivity","precision", ...
    "peakMaeMs","peakRmseMs","peakBiasMs","rrMaeMs","rrRmseMs","rrCoverage", ...
    "hrMaeBpm","hrRmseBpm","hrCoverage"];
sets=[{1:16},num2cell(1:16)];
for network=["RNN1","RNN2","RNN3"]
    for c=1:numel(sets)
        cfg=positionConfig(root,network,sets{c}); expected=positionSignature(root,cfg,shared,plan);
        subjects=table(); foldRows=table();
        for f=1:5
            path=fullfile(cfg.OutputRoot,sprintf('FOLD_%02d',f));
            files=dir(fullfile(path,'attempt_*','result.mat'));
            [~,order]=sort(string({files.folder})); files=files(order);
            for j=numel(files):-1:1
                try
                    saved=load(fullfile(files(j).folder,files(j).name),'trainingComplete', ...
                        'outerTestEvaluated','signature','subjectMetrics','selectedEpoch');
                    if ~saved.trainingComplete||~saved.outerTestEvaluated||~isequaln(saved.signature,expected), continue; end
                    t=saved.subjectMetrics;
                    assert(isequal(sort(t.subject),sort(shared.names(plan(f).test))));
                    t.networkName=repmat(network,height(t),1); t.configuration=repmat(cfg.ConfigName,height(t),1);
                    t.resultFile=repmat(string(fullfile(files(j).folder,files(j).name)),height(t),1);
                    subjects=[subjects;t]; %#ok<AGROW>
                    r=table(network,cfg.ConfigName,f,height(t),saved.selectedEpoch, ...
                        'VariableNames',{'network','configuration','fold','subjects','selectedEpoch'});
                    for metric=metrics
                        r.(metric)=mean(t.(metric),'omitnan');
                        r.(metric+"_nValid")=sum(isfinite(t.(metric)));
                    end
                    foldRows=[foldRows;r]; break; %#ok<AGROW>
                catch error
                    warning('Position:Aggregate','Risultato non usato (%s): %s',files(j).folder,error.message);
                end
            end
        end
        if isempty(subjects), continue; end
        assert(numel(unique(subjects.subject))==height(subjects),'Position:OOF','Duplicated OOF subject.');
        complete=height(foldRows)==5&&height(subjects)==9;
        r=table(network,cfg.ConfigName,numel(cfg.Sensor),height(foldRows),height(subjects),complete, ...
            'VariableNames',{'network','configuration','sensors','completedFolds','OOFsubjects','complete'});
        for metric=metrics
            r.(metric+"_subjectMean")=mean(subjects.(metric),'omitnan');
            r.(metric+"_subjectSD")=std(subjects.(metric),'omitnan');
            r.(metric+"_nValidSubjects")=sum(isfinite(subjects.(metric)));
            r.(metric+"_foldMean")=mean(foldRows.(metric),'omitnan');
            r.(metric+"_foldSD")=std(foldRows.(metric),'omitnan');
        end
        summary=[summary;r]; allSubjects=[allSubjects;subjects]; folds=[folds;foldRows]; %#ok<AGROW>
    end
end
folder=fullfile(root,'results','summary'); if ~isfolder(folder), mkdir(folder); end
if isempty(summary)
    fprintf('Nessun addestramento completato: non esistono ancora metriche di performance.\n'); return;
end
safeStudyTable(allSubjects,fullfile(folder,'OOF_subject_metrics.csv'));
safeStudyTable(folds,fullfile(folder,'fold_metrics.csv'));
safeStudyTable(summary,fullfile(folder,'configuration_metrics.csv'));
ranking=summary(summary.sensors==1 & summary.complete,:);
if ~isempty(ranking)
    ranking=sortrows(ranking,{'network','uniqueSampleCorr_subjectMean','uniqueSampleRmse_subjectMean'}, ...
        {'ascend','descend','ascend'});
    ranking.rank=zeros(height(ranking),1);
    for network=unique(ranking.network)', ix=find(ranking.network==network); ranking.rank(ix)=(1:numel(ix))'; end
    safeStudyTable(ranking,fullfile(folder,'single_sensor_ranking_COMPLETE_ONLY.csv'));
end
paired=table();
for network=unique(allSubjects.networkName)'
    baseline=allSubjects(allSubjects.networkName==network&allSubjects.configuration=="ALL16",:);
    other=allSubjects(allSubjects.networkName==network&allSubjects.configuration~="ALL16",:);
    for k=1:height(other)
        b=baseline(baseline.subject==other.subject(k),:); if isempty(b), continue; end
        r=table(network,other.configuration(k),other.subject(k), ...
            other.uniqueSampleCorr(k)-b.uniqueSampleCorr,other.uniqueSampleRmse(k)-b.uniqueSampleRmse, ...
            'VariableNames',{'network','configuration','subject','deltaCorrelation_vs_ALL16','deltaRMSE_vs_ALL16'});
        paired=[paired;r]; %#ok<AGROW>
    end
end
if ~isempty(paired), safeStudyTable(paired,fullfile(folder,'paired_differences_vs_ALL16.csv')); end
if showTable
    cols={'network','configuration','completedFolds','OOFsubjects','complete', ...
        'uniqueSampleCorr_subjectMean','uniqueSampleRmse_subjectMean','F1_50ms_subjectMean', ...
        'rrRmseMs_subjectMean','rrCoverage_subjectMean','hrMaeBpm_subjectMean','hrCoverage_subjectMean'};
    fig=figure('Name','STUDIO POSIZIONE | Metriche OOF','Color','white','Position',[40 100 1500 650]);
    uicontrol(fig,'Style','text','Units','normalized','Position',[.02 .9 .96 .08], ...
        'String','OOF per soggetto | verde: r >= 0.8; ambra: 0.5-0.8; rosso: < 0.5 | ranking solo con 5/5 fold', ...
        'BackgroundColor','white','FontSize',13,'HorizontalAlignment','left');
    values=table2cell(summary(:,cols));
    for k=1:size(values,1)
        for j=1:size(values,2), if isstring(values{k,j}), values{k,j}=char(values{k,j}); end, end
        r=summary.uniqueSampleCorr_subjectMean(k); color='#b42318';
        if r>=.8, color='#008566'; elseif r>=.5, color='#bd6500'; end
        values{k,6}=sprintf('<html><b><font color="%s">%.4f</font></b></html>',color,r);
    end
    uitable(fig,'Units','normalized','Position',[.02 .03 .96 .85],'Data',values, ...
        'ColumnName',cols,'RowName',[],'ColumnWidth','auto','FontSize',11);
end
end

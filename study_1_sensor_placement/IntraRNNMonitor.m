classdef IntraRNNMonitor < handle
    % Native checkpoints observe a single continuous Adam training call.
    properties
        data; train; val; preview; cfg; fold; view; directory; checkpoints;
        history=table(); subjectHistory=table(); seen=strings(0,1); meanTarget; tick;
    end
    methods
        function this=IntraRNNMonitor(data,train,val,preview,cfg,fold,view,directory)
            this.data=data; this.train=train; this.val=val; this.preview=preview;
            this.cfg=cfg; this.fold=fold; this.view=view; this.directory=directory;
            this.checkpoints=fullfile(directory,'epoch_checkpoints');
            this.meanTarget=recoveryTrainingMean(data,train); this.tick=tic;
        end
        function stop=observe(this,info)
            stop=false;
            epoch=0; if isfield(info,'Epoch')&&~isempty(info.Epoch), epoch=info.Epoch; end
            networkLivePresentation("progress",this.view,info,epoch);
            if toc(this.tick)<1&&string(info.State)~="done", return; end
            this.tick=tic; this.drain();
        end
        function drain(this)
            state=rng; restore=onCleanup(@()rng(state)); %#ok<NASGU>
            files=dir(fullfile(this.checkpoints,'net_checkpoint__*.mat'));
            numbers=arrayfun(@(f)str2double(regexp(f.name,'(?<=net_checkpoint__)\d+','match','once')),files);
            [~,order]=sort(numbers); files=files(order);
            for k=1:numel(files)
                if ismember(string(files(k).name),this.seen), continue; end
                try, saved=load(fullfile(files(k).folder,files(k).name),'net'); catch, break; end
                epoch=round(numbers(order(k))/max(1,floor(numel(this.train)/this.cfg.BatchSize)));
                assert(epoch==height(this.history)+1);
                [row,P,~,subjects]=this.measure(saved.net,epoch);
                subjects.network(:)=this.cfg.NetworkLabel;
                subjects.protocol(:)=this.cfg.RecoveryVersion;
                subjects.checkpointRule(:)="live_source_checkpoint_not_selected";
                this.history=[this.history;row]; this.seen(end+1,1)=string(files(k).name);
                this.subjectHistory=[this.subjectHistory;subjects];
                safeStudyTable(this.history,fullfile(this.directory,'live_metrics.csv'));
                safeStudyTable(this.subjectHistory,fullfile(this.directory,'live_validation_subject_history.csv'));
                safeStudyTable(selectSourceCheckpoint(this.history),fullfile(this.directory,'best_validation_so_far.csv'));
                qrsAuditWrite(fullfile(this.directory,'live_observation.mat'), ...
                    struct('history',this.history,'checkpoint',string(files(k).name)));
                this.render(P,row,epoch,"Checkpoint reale Adam continuo");
                try, networkLivePresentation("frame",this.view,epoch,1,.15);
                catch error, warning('Recovery:Export','%s',error.message); end
                fprintf('%s %s epoch %d | TRAIN r %.3f amp %.2f | VAL r %.3f amp %.2f skill %.3f\n', ...
                    this.cfg.Network,this.fold,epoch,row.trainCorrMean,row.trainStdRatio, ...
                    row.testCorrMean,row.validationStdRatio,row.validationSkill);
            end
        end
        function [row,P,cases,subjects]=measure(this,net,epoch)
            V=predict(net,this.data.X(this.val),'MiniBatchSize',this.cfg.BatchSize);
            T=predict(net,this.data.X(this.train),'MiniBatchSize',this.cfg.BatchSize);
            [row,cases,subjects]=evaluateMaioranaWindows(this.data.Y(this.val),V,this.data.ids(this.val), ...
                this.data.names,this.data.startTimes(this.val),this.cfg,this.fold,epoch);
            tr=recoverySignalMetrics(this.data.Y(this.train),T,this.data.ids(this.train), ...
                this.meanTarget,this.data.startTimes(this.train),this.cfg.Fs);
            va=recoverySignalMetrics(this.data.Y(this.val),V,this.data.ids(this.val), ...
                this.meanTarget,this.data.startTimes(this.val),this.cfg.Fs);
            row.trainCorrMean=tr.corr; row.trainRmseMean=tr.rmse; row.trainStdRatio=tr.stdRatio;
            row.validationStdRatio=va.stdRatio; row.trainSkill=tr.skill; row.validationSkill=va.skill;
            row.validationBaselineRmse=va.baselineRmse;
            P=cell(1,numel(this.preview));
            for j=1:numel(this.preview)
                id=this.preview(j); pos=find(this.train==id,1);
                if isempty(pos), pos=find(this.val==id,1); P{j}=V{pos}; else, P{j}=T{pos}; end
            end
        end
        function render(this,P,row,epoch,stage)
            stage=stage+sprintf(' | TRAIN r %.3f | amp TRAIN/VAL %.2f/%.2f', ...
                row.trainCorrMean,row.trainStdRatio,row.validationStdRatio);
            if ~isempty(this.history)
                best=selectSourceCheckpoint(this.history);
                stage=stage+sprintf(' | best VAL: epoca %d r %.3f',best.epoch,best.testCorrMean);
            end
            try
                networkLivePresentation("update",this.view,this.data.Y(this.preview),P, ...
                    this.history,epoch,stage,row);
                fig=findall(groot,'Type','figure','Tag',this.view.tag);
                axes=findall(fig(1),'Type','axes');
                for ax=axes'
                    if string(ax.Title.String)=="Correlazione"
                        hold(ax,'on'); plot(ax,this.history.epoch,this.history.trainCorrMean,'--','Color',[.1 .15 .2]);
                        legend(ax,{'Validation','Training'},'Location','southwest');
                    elseif string(ax.Title.String)=="RMSE"
                        hold(ax,'on'); plot(ax,this.history.epoch,this.history.trainRmseMean,'--','Color',[.1 .15 .2]);
                        yline(ax,row.validationBaselineRmse,':','Media training');
                    end
                end
                drawnow;
            catch error, warning('Recovery:Live','Metrics saved; graphics: %s',error.message); end
        end
    end
end

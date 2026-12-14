function fig=browseIntraResults(cfg)
file=fullfile(cfg.outputRoot,'audit_results.mat');
assert(isfile(file),'QrsAudit:Browser','Prima completare uno split e lanciare run_05_browser_risultati.m.');
saved=load(file,'audit'); audit=saved.audit; cases=audit.cases;
assert(~any(string({cases.subject})=="sub1.mat"),'Intra:ExcludedSubject', ...
    'Un risultato contiene il soggetto escluso.');
cfg.detector=audit.cfg.detector;
fig=figure('Color',[.97 .98 .99],'Name','Audit generalizzazione QRS / RR / HR', ...
    'NumberTitle','off','Position',[45 50 1560 910],'MenuBar','figure','ToolBar','figure');
protocol=popup([.025 .943 .285 .035]); network=popup([.32 .943 .115 .035]);
dataset=popup([.445 .943 .14 .035]); fold=popup([.595 .943 .13 .035]);
subject=popup([.735 .943 .24 .035]);
window=popup([.025 .885 .39 .038]); tolerance=popup([.425 .885 .12 .038]);
set(tolerance,'String',{'50 ms','25 ms'},'Callback',@(~,~)draw());
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.555 .885 .04 .038], ...
    'String','<','TooltipString','Finestra precedente','Callback',@(~,~)step(-1));
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.60 .885 .04 .038], ...
    'String','>','TooltipString','Finestra successiva','Callback',@(~,~)step(1));
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.65 .885 .15 .038], ...
    'String','Salva PNG + FIG','Callback',@(~,~)saveImage());
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.81 .885 .165 .038], ...
    'String','Revisione riferimento','Callback',@(~,~)review());
ax1=axes(fig,'Position',[.055 .625 .64 .20]);
ax2=axes(fig,'Position',[.055 .38 .64 .165]);
ax3=axes(fig,'Position',[.055 .14 .64 .165]);
measure=uitable(fig,'Units','normalized','Position',[.73 .49 .25 .345], ...
    'ColumnName',{'Misura','Valore'},'ColumnWidth',{225 130},'RowName',[],'FontSize',11);
intervals=uitable(fig,'Units','normalized','Position',[.73 .15 .25 .285], ...
    'ColumnName',{'RR rif. ms','RR ric. ms','Errore ms'},'ColumnWidth',{110 110 110},'RowName',[]);
footer=uicontrol(fig,'Style','text','Units','normalized','Position',[.025 .025 .95 .065], ...
    'HorizontalAlignment','left','BackgroundColor',[.97 .98 .99],'FontSize',11);
protocols=unique(string({cases.protocol}),'stable');
set(protocol,'String',cellstr(protocols),'Value',1,'Callback',@(~,~)updateNetwork());
set(network,'Callback',@(~,~)updateDataset()); set(dataset,'Callback',@(~,~)updateFold());
set(fold,'Callback',@(~,~)updateSubject()); set(subject,'Callback',@(~,~)updateWindow());
set(window,'Callback',@(~,~)draw());
selection=1; updateNetwork();
setappdata(fig,'auditControls',struct('protocol',protocol,'network',network,'dataset',dataset, ...
    'fold',fold,'subject',subject,'window',window,'tolerance',tolerance));

    function h=popup(position)
        h=uicontrol(fig,'Style','popupmenu','Units','normalized','Position',position, ...
            'FontSize',11,'BackgroundColor','white');
    end
    function value=selected(h)
        options=string(get(h,'String')); value=options(get(h,'Value'));
    end
    function mask=base()
        mask=string({cases.protocol})==selected(protocol);
    end
    function updateNetwork()
        mask=base(); fill(network,unique(string({cases(mask).network}),'stable')); updateDataset();
    end
    function updateDataset()
        mask=base() & string({cases.network})==selected(network);
        fill(dataset,unique(string({cases(mask).dataset}),'stable')); updateFold();
    end
    function updateFold()
        mask=base() & string({cases.network})==selected(network) & string({cases.dataset})==selected(dataset);
        fill(fold,unique(string({cases(mask).fold}),'stable')); updateSubject();
    end
    function updateSubject()
        mask=base() & string({cases.network})==selected(network) & ...
            string({cases.dataset})==selected(dataset) & string({cases.fold})==selected(fold);
        fill(subject,unique(string({cases(mask).subject}),'stable')); updateWindow();
    end
    function updateWindow()
        mask=base() & string({cases.network})==selected(network) & ...
            string({cases.dataset})==selected(dataset) & string({cases.fold})==selected(fold) ...
            & string({cases.subject})==selected(subject);
        selection=find(mask,1); a=cases(selection);
        labels=strings(numel(a.Y),1);
        for j=1:numel(labels)
            w=a.windowRows(j,:);
            labels(j)=sprintf('Finestra %d | t %.2f s | r %.3f | F1 univoca %.3f', ...
                j,w.startSeconds,w.waveformCorr,w.ownedF1);
        end
        fill(window,labels); draw();
    end
    function fill(h,values)
        set(h,'String',cellstr(values),'Value',1);
    end
    function step(delta)
        set(window,'Value',max(1,min(numel(cases(selection).Y),get(window,'Value')+delta))); draw();
    end
    function draw()
        a=cases(selection); k=get(window,'Value'); tol=50;
        if get(tolerance,'Value')==2, tol=25; end
        t=(0:numel(a.Y{k})-1)/a.fs;
        d=a.metrics50; if tol==25, d=a.metrics25; end
        cla(ax1); plot(ax1,t,a.Y{k},'Color',[.12 .18 .23],'LineWidth',1.3); hold(ax1,'on');
        plot(ax1,t,a.P{k},'Color',[.83 .12 .31],'LineWidth',1.3);
        legend(ax1,{'ECG riferimento','ECG ricostruito'},'Location','northeast');
        role="VALIDATION"; if contains(a.selection,"held_out"), role="TEST"; end
        title(ax1,sprintf('%s | %s %s | %s %s | finestra %d | r %.3f',a.dataset,a.network, ...
            a.fold,role,a.subject,k,a.windowRows.waveformCorr(k)),'Interpreter','none');
        trace(ax2,a.Y{k},a.referencePeaks,d.matches(:,1),'Riferimento',k,a,t,true);
        trace(ax3,a.P{k},a.predictionPeaks,d.matches(:,2),'Ricostruito',k,a,t,false);
        for ax=[ax1 ax2 ax3]
            grid(ax,'on'); xlim(ax,[0 t(end)]); ylabel(ax,'ECG normalizzato');
            xlabel(ax,'Tempo nella finestra [s]');
            xline(ax,(a.ownedFirst(k)-a.windowStarts(k))/a.fs,':','HandleVisibility','off');
            xline(ax,(a.ownedLast(k)-a.windowStarts(k))/a.fs,':','HandleVisibility','off');
        end
        center=a.startTimes(k)+t(end)/2;
        bi=find(a.blockRows.startSeconds<=center,1,'last'); b=a.blockRows(bi,:);
        s=a.subjectRow;
        values={'F1 soggetto ('+string(tol)+' ms)',sprintf('%.3f',d.f1); ...
            'Sensibilita soggetto',sprintf('%.3f',d.sensitivity); ...
            'Precisione soggetto',sprintf('%.3f',d.precision); ...
            'TP / FP / FN soggetto',sprintf('%d / %d / %d',d.tp,d.fp,d.fn); ...
            'MAE picchi [ms]',sprintf('%.2f',d.peakMaeMs); ...
            'RMSE RR associati [ms]',sprintf('%.2f',d.rrRmseMs); ...
            'Copertura RR soggetto',sprintf('%.1f%%',100*d.rrCoverage); ...
            'HR rif. blocco [bpm]',sprintf('%.2f',b.HRReference); ...
            'HR ric. blocco [bpm]',sprintf('%.2f',b.HRPrediction); ...
            'Errore HR blocco [bpm]',sprintf('%.2f',b.HRAbsoluteError); ...
            'MAE HR soggetto [bpm]',sprintf('%.2f',s.hrMaeBpm); ...
            'Copertura HR soggetto',sprintf('%.1f%%',100*s.hrCoverage); ...
            'Checkpoint epoca',sprintf('%.2f',a.selectedEpoch)};
        values=cellfun(@(v)char(string(v)),values,'UniformOutput',false);
        set(measure,'Data',values);
        pairMask=false(numel(d.rrErrorsMs),1);
        if ~isempty(d.rrPairs)
            ends=a.referencePeaks(d.rrPairs(:,3)); startsRR=a.referencePeaks(d.rrPairs(:,1));
            pairMask=ends>=a.windowStarts(k) & startsRR<=a.windowStarts(k)+numel(t)-1;
        end
        set(intervals,'Data',[d.rrReferenceMs(pairMask),d.rrPredictionMs(pairMask),d.rrErrorsMs(pairMask)]);
        set(footer,'String',sprintf(['%s | fs %.0f Hz | linee verticali: regione contata una sola volta\n' ...
            'HR: blocco %.2f-%.2f s | Rif.: %s | Ric.: %s | %s'], ...
            a.referenceStatus,a.fs,b.startSeconds,b.endSeconds,b.referenceStatus,b.predictionStatus,a.selection));
        drawnow;
    end
    function trace(ax,signal,peaks,matched,label,k,a,t,isReference)
        cla(ax); plot(ax,t,signal,'Color',[.12 .18 .23],'LineWidth',1.2); hold(ax,'on');
        in=peaks>=a.ownedFirst(k) & peaks<=a.ownedLast(k);
        matchedMask=false(size(peaks)); matchedMask(matched)=true;
        good=peaks(in & matchedMask)-a.windowStarts(k)+1;
        bad=peaks(in & ~matchedMask)-a.windowStarts(k)+1;
        scatter(ax,t(good),signal(good),45,[.0 .48 .37],'v','filled');
        color=[.86 .39 .02]; marker='^'; badText='Falso positivo';
        if isReference, color=[.48 .22 .70]; marker='x'; badText='Battito mancato'; end
        scatter(ax,t(bad),signal(bad),55,color,marker,'LineWidth',1.6);
        title(ax,label); legend(ax,{'ECG','Picco associato',badText},'Location','northeast');
    end
    function saveImage()
        a=cases(selection); folder=fullfile(cfg.outputRoot,'browser_exports');
        if ~isfolder(folder), mkdir(folder); end
        stamp=string(datetime('now','Format','yyyyMMdd_HHmmss_SSS'));
        tag=a.dataset+"_"+a.network+"_"+a.fold+"_"+a.subject+"_w"+get(window,'Value')+"_"+stamp;
        qrsAuditSaveFigure(fig,fullfile(folder,tag));
        set(footer,'String',"Salvati PNG e FIG: "+fullfile(folder,tag));
    end
    function review()
        a=cases(selection); a.reviewEntryPoint="browser_prediction_previously_visible";
        reviewQrsReference(a,get(window,'Value'),cfg);
    end
end

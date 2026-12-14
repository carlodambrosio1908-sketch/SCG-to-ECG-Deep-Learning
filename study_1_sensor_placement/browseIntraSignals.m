function fig=browseIntraSignals(cfg)
% Window normalization is identical to the training window, not whole-record scaling.
fig=figure('Name','STUDIO POSIZIONE | 16 accelerometri | Preprocessing e assi','NumberTitle','off', ...
    'Color','white','Position',[70 60 1450 900]);
dataset=uicontrol(fig,'Style','popupmenu','String',cellstr("ACC"+compose('%02d',1:16)), ...
    'Units','normalized','Position',[.02 .94 .16 .04],'Callback',@loadRecord);
subject=uicontrol(fig,'Style','popupmenu','Units','normalized','Position',[.20 .94 .15 .04],'Callback',@loadRecord);
channel=uicontrol(fig,'Style','popupmenu','String',{'ECG','SCG X','SCG Y','SCG Z'}, ...
    'Units','normalized','Position',[.37 .94 .12 .04],'Callback',@drawSignals);
mode=uicontrol(fig,'Style','popupmenu','String',{'Raw / filtrato / normalizzato','Assi originali / corretti'}, ...
    'Units','normalized','Position',[.51 .94 .25 .04],'Callback',@drawSignals);
uicontrol(fig,'Style','pushbutton','String','Salva PNG + FIG','Units','normalized', ...
    'Position',[.79 .94 .18 .04],'Callback',@saveView);
status=uicontrol(fig,'Style','text','BackgroundColor','white','HorizontalAlignment','left', ...
    'Units','normalized','Position',[.02 .85 .96 .075],'FontSize',10);
slider=uicontrol(fig,'Style','slider','Units','normalized','Position',[.12 .035 .70 .025],'Callback',@drawSignals);
uicontrol(fig,'Style','pushbutton','String','<','Units','normalized','Position',[.02 .03 .07 .035],'Callback',@(~,~)step(-1));
uicontrol(fig,'Style','pushbutton','String','>','Units','normalized','Position',[.85 .03 .07 .035],'Callback',@(~,~)step(1));
axesHandles=gobjects(1,3);
for k=1:3, axesHandles(k)=axes(fig,'Position',[.075 .64-(k-1)*.265 .88 .19]); end
rec=[]; names=strings(0,1); changeDataset();
% Tests can drive actual callbacks without an external GUI automation dependency.
setappdata(fig,'controls',struct('dataset',dataset,'subject',subject,'channel',channel, ...
    'mode',mode,'slider',slider,'axes',axesHandles));

    function changeDataset(varargin)
        folder=cfg.DatasetRoot; pattern='sub*.mat';
        files=dir(fullfile(folder,pattern)); names=string({files.name}); numbers=zeros(size(names));
        for j=1:numel(names), numbers(j)=str2double(regexp(names(j),'\d+','match','once')); end
        keep=ismember(numbers,cfg.IncludedSubjects); names=names(keep); numbers=numbers(keep);
        [~,order]=sort(numbers); names=names(order);
        assert(numel(names)==9&&~any(names=="sub1.mat"),'Intra:BrowserSubjects', ...
            'Il browser deve contenere soltanto i nove soggetti inclusi.');
        subject.String=cellstr(names); subject.Value=1; loadRecord();
    end
    function loadRecord(varargin)
        cfg.Sensor=dataset.Value;
        fig.Pointer='watch'; cleanup=onCleanup(@()set(fig,'Pointer','arrow')); %#ok<NASGU>
        status.String='Caricamento...'; drawnow;
        rec=readCrossDatasetRecord("Multichannel",names(subject.Value),cfg);
        if isfield(cfg,'CentralSeconds'), rec=selectCentralRecord(rec,cfg); end
        L=round(cfg.Fs*cfg.WindowSeconds); hop=round(L*(1-cfg.Overlap));
        count=floor((size(rec.filtered,1)-L)/hop)+1;
        slider.Min=1; slider.Max=max(2,count); slider.Value=1;
        slider.SliderStep=[1/max(1,count-1),min(1,10/max(1,count-1))];
        setappdata(fig,'record',rec); drawSignals();
    end
    function step(delta)
        slider.Value=max(slider.Min,min(slider.Max,round(slider.Value)+delta)); drawSignals();
    end
    function drawSignals(varargin)
        if isempty(rec), return; end
        L=round(cfg.Fs*cfg.WindowSeconds); hop=round(L*(1-cfg.Overlap));
        count=floor((size(rec.filtered,1)-L)/hop)+1;
        window=min(count,max(1,round(slider.Value))); start=1+(window-1)*hop; idx=start:start+L-1;
        t=rec.time(idx); a=t(1); b=t(end); c=channel.Value;
        block=rec.filtered(idx,:); [normed,flat]=commonNormalizeWindow(block,rec.labelPolarity);
        for ax=axesHandles, cla(ax,'reset'); end
        if mode.Value==1
            mask=rec.rawTime>=a & rec.rawTime<=b;
            % Raw trace uses the common anatomical sign/order, before filtering.
            rawAligned=[rec.raw(:,1),rec.raw(:,2:4)*rec.axisTransform'];
            plot(axesHandles(1),rec.rawTime(mask),rawAligned(mask,c),'Color',[.18 .25 .31]);
            title(axesHandles(1),'Raw: convenzione degli assi applicata, non filtrato');
            plot(axesHandles(2),t,block(:,c),'Color',[0 .45 .36]); title(axesHandles(2),'FIR Maiorana a 800 Hz + resampling 250 Hz');
            plot(axesHandles(3),t,normed(:,c),'Color',[.80 .08 .26]);
            if c==1, title(axesHandles(3),'Etichetta ECG: mediana zero / P99 assoluto / polarita canonica');
            else, title(axesHandles(3),'Ingresso SCG: media zero / deviazione standard uno, per asse'); end
            ylabel(axesHandles(1),'Unita native'); ylabel(axesHandles(2),'Unita convertite');
            ylabel(axesHandles(3),'Unita normalizzate'); yline(axesHandles(3),0,':');
        else
            mask=rec.rawTime>=a & rec.rawTime<=b;
            for axis=1:3
                source=find(rec.axisTransform(axis,:)~=0); signValue=rec.axisTransform(axis,source);
                original=rec.raw(mask,source+1); corrected=signValue*original;
                plot(axesHandles(axis),rec.rawTime(mask),original,'Color',[.18 .25 .31]); hold(axesHandles(axis),'on');
                plot(axesHandles(axis),rec.rawTime(mask),corrected,'--','Color',[.80 .08 .26]);
                title(axesHandles(axis),sprintf('Asse %s = %+d x canale originale SCG%d',char('X'+axis-1),signValue,source));
                legend(axesHandles(axis),{'Originale selezionato','Corretto'},'Location','best'); ylabel(axesHandles(axis),'Unita native');
            end
        end
        for ax=axesHandles, grid(ax,'on'); xlim(ax,[a b]); xlabel(ax,'Tempo originale [s]'); end
        lead=string(rec.metadata.ecgLead);
        textStatus=sprintf('%s | %s | finestra %d/%d | %.2f-%.2f s | fs %.0f -> %.0f Hz | ECG %s\n%s\nMissing raw max %.3f%% | piatto in finestra: %s | coordinate [%.1f, %.1f] mm (NaN = non documentate)', ...
            rec.dataset,rec.name,window,count,a,b,rec.sourceFs,rec.fs,lead,rec.axisText, ...
            100*max(rec.missingFraction),mat2str(flat),rec.metadata.locxMm,rec.metadata.locyMm);
        if rec.dataset=="Multichannel" && rec.metadata.matFs~=rec.sourceFs
            textStatus=[textStatus sprintf(' | MAT FS %.0f discordante: policy autori %.0f Hz', ...
                rec.metadata.matFs,rec.sourceFs)];
        end
        status.String=[textStatus sprintf('\nPolarita etichetta ECG %+d; nessuna modifica SCG da ECG',rec.labelPolarity)];
        setappdata(fig,'normalizedWindow',normed); setappdata(fig,'windowIndex',window); drawnow;
    end
    function saveView(varargin)
        [file,folder]=uiputfile('*.png','Salva vista',sprintf('%s_%s_window%d.png',rec.dataset,rec.name,round(slider.Value)));
        if isequal(file,0), return; end
        frame=getframe(fig); imwrite(frame.cdata,fullfile(folder,file));
        [~,base]=fileparts(file); savefig(fig,fullfile(folder,base+".fig"));
    end
end

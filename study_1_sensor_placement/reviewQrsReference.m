function fig=reviewQrsReference(a,k,cfg)
% Reference-only editor: never show reconstruction while defining labels.
fig=figure('Color','white','Name','Revisione solo ECG riferimento','NumberTitle','off', ...
    'Position',[110 120 1120 650]);
ax=axes(fig,'Position',[.075 .24 .88 .64]);
[peaks,~,baseFile]=qrsAuditLoadAnnotation(a,cfg); a.referencePeaks=peaks; a.annotationFile=baseFile;
mode=uicontrol(fig,'Style','popupmenu','Units','normalized','Position',[.08 .09 .20 .05], ...
    'String',{'Aggiungi picco','Rimuovi picco'},'FontSize',12);
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.34 .09 .29 .05], ...
    'String','Salva revisione della finestra','Callback',@(~,~)saveReview());
uicontrol(fig,'Style','pushbutton','Units','normalized','Position',[.69 .09 .20 .05], ...
    'String','Ripristina finestra automatica','Callback',@(~,~)resetWindow());
set(fig,'WindowButtonDownFcn',@click);
t=(0:numel(a.Y{k})-1)/a.fs;
draw();
    function draw()
        cla(ax); plot(ax,t,a.Y{k},'Color',[.12 .18 .23],'LineWidth',1.5); hold(ax,'on');
        idx=peaks(peaks>=a.ownedFirst(k) & peaks<=a.ownedLast(k))-a.windowStarts(k)+1;
        scatter(ax,t(idx),a.Y{k}(idx),55,[0 .48 .37],'v','filled');
        xline(ax,(a.ownedFirst(k)-a.windowStarts(k))/a.fs,':');
        xline(ax,(a.ownedLast(k)-a.windowStarts(k))/a.fs,':');
        title(ax,sprintf('%s | %s | finestra %d | SOLO riferimento',a.dataset,a.subject,k),'Interpreter','none');
        xlabel(ax,'Tempo nella finestra [s]'); ylabel(ax,'ECG normalizzato'); grid(ax,'on'); xlim(ax,[0 t(end)]);
    end
    function click(~,~)
        hit=hittest(fig); if ~isequal(ancestor(hit,'axes'),ax), return; end
        point=get(ax,'CurrentPoint'); sample=round(point(1,1)*a.fs)+a.windowStarts(k);
        if sample<a.ownedFirst(k) || sample>a.ownedLast(k), return; end
        if get(mode,'Value')==1
            peaks=unique([peaks;sample]);
        else
            candidates=find(peaks>=a.ownedFirst(k) & peaks<=a.ownedLast(k));
            if isempty(candidates), return; end
            [distance,index]=min(abs(peaks(candidates)-sample));
            if distance<=round(.08*a.fs), peaks(candidates(index))=[]; end
        end
        draw();
    end
    function resetWindow()
        peaks=peaks(peaks<a.ownedFirst(k) | peaks>a.ownedLast(k));
        auto=a.automaticReferencePeaks;
        peaks=sort([peaks;auto(auto>=a.ownedFirst(k)&auto<=a.ownedLast(k))]); draw();
    end
    function saveReview()
        answer=inputdlg({'Revisore','Motivo / esito della revisione'},'Tracciabilita',1,{'',''});
        if isempty(answer), return; end
        if any(strlength(strip(string(answer)))==0), errordlg('Revisore e motivo sono obbligatori.'); return; end
        qrsAuditSaveAnnotation(a,peaks,k,answer{1},answer{2},cfg);
        [peaks,~,a.annotationFile]=qrsAuditLoadAnnotation(a,cfg); a.referencePeaks=peaks;
        msgbox('Revisione salvata separatamente. Rieseguire l''audit per aggiornare le metriche.');
    end
end

function savePositionPreview(cases,directory,network)
fig=figure('Color','white','Name',network+" | TEST OOF",'NumberTitle','off','Position',[50 60 1300 800]);
layout=tiledlayout(fig,numel(cases),2,'TileSpacing','compact','Padding','compact');
title(layout,network+" | TEST dopo selezione su validation",'Interpreter','none');
for s=1:numel(cases)
    a=cases(s); selected=[1,max(1,ceil(numel(a.Y)/2))];
    for k=selected
        ax=nexttile(layout); t=(0:numel(a.Y{k})-1)/a.fs;
        plot(ax,t,a.Y{k},'Color',[.11 .16 .22],'LineWidth',1.3); hold(ax,'on');
        plot(ax,t,a.P{k},'Color',[.82 .10 .27],'LineWidth',1.3); grid(ax,'on');
        title(ax,sprintf('%s | w %d | r %.3f',a.subject,k,a.windowRows.waveformCorr(k)),'Interpreter','none');
        xlabel(ax,'Tempo [s]'); ylabel(ax,'ECG centrato / P99'); legend(ax,{'Riferimento','Ricostruito'});
    end
end
exportgraphics(fig,fullfile(directory,'test_preview.png'),'Resolution',150);
savefig(fig,fullfile(directory,'test_preview.fig'));
end

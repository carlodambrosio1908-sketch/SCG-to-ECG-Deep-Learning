function saveDeep631Preview(cases,directory,network)
fig=figure('Color','white','Name',network+" | TEST Multichannel ACC2", ...
    'NumberTitle','off','Position',[50 60 1300 860]);
layout=tiledlayout(fig,max(1,numel(cases)),2,'TileSpacing','compact','Padding','compact');
title(layout,network+" DEEP | ACC2 | TEST dopo selezione su validation");
for s=1:numel(cases)
    a=cases(s);
    for k=1:min(2,numel(a.Y))
        ax=nexttile(layout); time=(0:numel(a.Y{k})-1)/a.fs;
        plot(ax,time,a.Y{k},'Color',[.11 .16 .22],'LineWidth',1.3); hold(ax,'on');
        plot(ax,time,a.P{k},'Color',[.82 .10 .27],'LineWidth',1.3); grid(ax,'on');
        title(ax,a.subject+" | finestra "+string(k),'Interpreter','none');
        xlabel(ax,'Tempo [s]'); ylabel(ax,'ECG centrato / P99');
        legend(ax,{'Riferimento','Ricostruito'});
    end
end
try
    exportgraphics(fig,fullfile(directory,'test_preview.png'),'Resolution',150);
    savefig(fig,fullfile(directory,'test_preview.fig'));
catch error
    warning('Deep631:Preview','Preview non salvata: %s',error.message);
end
end

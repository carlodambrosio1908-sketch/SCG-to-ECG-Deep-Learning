function qrsAuditSaveFigure(fig,prefix)
% getframe preserves UI tables/menus, unlike exportgraphics on classic figures.
folder=fileparts(prefix); if ~isfolder(folder), mkdir(folder); end
drawnow; frame=getframe(fig); imwrite(frame.cdata,char(string(prefix)+".png"));
% FIG is an editable snapshot; callbacks would serialize the entire audit.
controls=findall(fig,'Type','uicontrol'); callbacks=cell(numel(controls),1);
for k=1:numel(controls), callbacks{k}=get(controls(k),'Callback'); set(controls(k),'Callback',[]); end
cleanup=onCleanup(@()restoreCallbacks(controls,callbacks));
savefig(fig,char(string(prefix)+".fig"));
clear cleanup;
end
function restoreCallbacks(controls,callbacks)
for j=1:numel(controls)
    if isgraphics(controls(j)), set(controls(j),'Callback',callbacks{j}); end
end
end

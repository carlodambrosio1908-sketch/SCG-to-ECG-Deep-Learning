function mixedExportTestResults(foldDirectory)
% Export saved, frozen-model evaluations. Never predicts or trains a network.
files=dir(fullfile(foldDirectory,'evaluation','*.mat')); if isempty(files), return; end
modelFile=fullfile(foldDirectory,'trained_model.mat');
selected=load(modelFile,'attemptDirectory','selectedEpoch'); output=char(selected.attemptDirectory);
assert(isfolder(output)); modelBefore=externalFileHash(modelFile);
cases=cell(1,numel(files));
for k=1:numel(files)
 saved=load(fullfile(files(k).folder,files(k).name),'auditCase','modelHash');
 assert(saved.modelHash==modelBefore); cases{k}=saved.auditCase;
end
fields=["subjectRow","windowRows","blockRows","peakRows","rrRows"];
names=["test_subject_metrics","test_windowRows","test_blockRows","test_peakRows","test_rrRows"];
for j=1:numel(fields)
 rows=table();
 for k=1:numel(cases), rows=[rows;cases{k}.(fields(j))]; end %#ok<AGROW>
 qrsAuditWrite(fullfile(output,names(j)+".csv"),rows);
end
subjectRows=readtable(fullfile(output,'test_subject_metrics.csv'),'TextType','string');
qrsAuditWrite(fullfile(output,'CEBS_external_subject_metrics.csv'),subjectRows(subjectRows.dataset=="CEBS",:));
qrsAuditWrite(fullfile(output,'source_test_subject_metrics.csv'),subjectRows(subjectRows.dataset~="CEBS",:));
previewFolder=fullfile(output,'test_subject_previews'); if ~isfolder(previewFolder), mkdir(previewFolder); end
descriptions=cell(1,numel(cases));
for k=1:numel(cases)
 a=cases{k}; stem=a.dataset+"_"+regexprep(a.subject,'[^A-Za-z0-9_]','_');
 png=fullfile(previewFolder,stem+".png"); figFile=fullfile(previewFolder,stem+".fig");
 if ~isfile(png)
  fig=figure('Color','white','Position',[40 60 1250 690],'NumberTitle','off');
  layout=tiledlayout(fig,2,1,'TileSpacing','compact','Padding','compact');
  r=a.subjectRow;
  title(layout,sprintf('%s | fold %s | %s %s | epoca selezionata %d',a.network,a.fold,a.dataset,a.subject,a.selectedEpoch),'Interpreter','none');
  subtitle(layout,sprintf('TEST congelato | r %.3f | F1 50 ms %.3f | HR MAE %.2f bpm | copertura HR %.0f%%', ...
   r.uniqueSampleCorr,r.F1_50ms,r.hrMaeBpm,100*r.hrCoverage),'Interpreter','none');
  chosen=[1,ceil(numel(a.Y)/2)];
  for w=chosen, ax=nexttile(layout); drawWindow(ax,a,w); end
  exportgraphics(fig,png,'Resolution',120); savefig(fig,figFile); close(fig);
 end
 descriptions{k}=struct('network',a.network,'fold',a.fold,'dataset',a.dataset,'subject',a.subject, ...
  'selectedEpoch',a.selectedEpoch,'correlation',a.subjectRow.uniqueSampleCorr,'F1_50ms',a.subjectRow.F1_50ms, ...
  'hrMaeBpm',a.subjectRow.hrMaeBpm,'hrCoverage',a.subjectRow.hrCoverage,'sampleStepSeconds',2/a.fs, ...
  'startTimes',a.startTimes,'Y',{cellfun(@(x)round(double(x(1:2:end)),5),a.Y,'UniformOutput',false)}, ...
  'P',{cellfun(@(x)round(double(x(1:2:end)),5),a.P,'UniformOutput',false)}, ...
  'windowCorrelation',a.windowRows.waveformCorr,'windowRMSE',a.windowRows.waveformRmse);
end
for dataset=["Multichannel","Kaisti","CEBS"]
 ids=find(cellfun(@(a)a.dataset==dataset,cases)); if isempty(ids), continue; end
 gif=fullfile(output,"test_"+dataset+".gif"); temporary=string(tempname(output))+".gif";
 for j=1:numel(ids)
  a=cases{ids(j)}; stem=a.dataset+"_"+regexprep(a.subject,'[^A-Za-z0-9_]','_');
  rgb=imread(fullfile(previewFolder,stem+".png")); [indexed,map]=rgb2ind(rgb,256);
  if j==1, imwrite(indexed,map,temporary,'gif','LoopCount',Inf,'DelayTime',.8);
  else, imwrite(indexed,map,temporary,'gif','WriteMode','append','DelayTime',.8); end
 end
 movefile(temporary,gif,'f');
 for page=1:ceil(numel(ids)/5)
  at=ids((page-1)*5+1:min(page*5,numel(ids)));
  fig=figure('Color','white','Position',[40 60 1320 max(420,240*numel(at))],'NumberTitle','off');
  layout=tiledlayout(fig,numel(at),2,'TileSpacing','compact','Padding','compact');
  title(layout,dataset+" | TEST dopo selezione su validation sorgente",'Interpreter','none');
  for k=at
   a=cases{k};
   for w=[1,ceil(numel(a.Y)/2)], ax=nexttile(layout); drawWindow(ax,a,w); end
  end
  png=fullfile(output,sprintf('test_%s_page_%02d.png',dataset,page));
  exportgraphics(fig,png,'Resolution',110); savefig(fig,replace(png,'.png','.fig')); close(fig);
  if page==1 && dataset~="CEBS", copyfile(png,fullfile(output,'test_preview.png')); end
 end
end
qrsAuditWrite(fullfile(output,'interactive_data.js'),"window.MIXED_CASES="+string(jsonencode(descriptions))+";");
mixedWriteInteractive(output);
externalWriteJSON(fullfile(output,'test_visual_manifest.json'),struct('savedEvaluations',numel(cases), ...
 'modelSHA256',modelBefore,'fixedPreviewWindows',"first and middle; no best-case selection", ...
 'displaySamplingHz',125,'metricsSamplingHz',250,'optimizerUpdates',0));
assert(externalFileHash(modelFile)==modelBefore);
end
function drawWindow(ax,a,w)
t=(0:numel(a.Y{w})-1)/a.fs;
plot(ax,t,a.Y{w},'Color',[.11 .16 .22],'LineWidth',1.3); hold(ax,'on');
plot(ax,t,a.P{w},'Color',[.82 .10 .27],'LineWidth',1.3); grid(ax,'on'); xlim(ax,[0 4]);
values=[double(a.Y{w}(:));double(a.P{w}(:))]; lim=max(1.25,max(abs(values))*1.05); ylim(ax,[-lim lim]);
title(ax,sprintf('%s %s | finestra %d | r %.3f | RMSE %.4f',a.dataset,a.subject,w, ...
 a.windowRows.waveformCorr(w),a.windowRows.waveformRmse(w)),'Interpreter','none');
xlabel(ax,'Tempo nella finestra [s]'); ylabel(ax,'ECG centrato / P99');
legend(ax,{'ECG riferimento','ECG ricostruito'},'Location','southoutside','Orientation','horizontal');
end

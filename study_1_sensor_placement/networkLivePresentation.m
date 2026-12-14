function output = networkLivePresentation(action,varargin)
%RNN2LIVEPRESENTATION Solo grafica: non modifica rete, dati o metriche.
output = [];
switch action
    case "create"
        output = createView(varargin{:});
    case "update"
        updateView(varargin{:});
    case "progress"
        try
            output = showProgress(varargin{:});
        catch visualError
            warning("RNN2Live:ProgressOnly","Aggiornamento grafico: %s",visualError.message);
            output = false;
        end
    case "frame"
        appendFrame(varargin{:});
    case "rebuildGif"
        rebuildGif(varargin{:});
    case "final"
        view = varargin{1};
        fig = ensureFigure(view);
        exportgraphics(fig,fullfile(view.directory,"live_preview_final.png"), ...
            "Resolution",150,"BackgroundColor","white");
        savefig(fig,fullfile(view.directory,"live_preview_final.fig"));
    case "static"
        staticPreview(varargin{:});
    case "summary"
        summaryPlot(varargin{:});
    otherwise
        error("RNN2Live:ViewAction","Azione grafica non riconosciuta: %s",action);
end
end

function theme = presentationTheme()
theme.bg = [1 1 1];
theme.panel = [0.97 0.98 0.99];
theme.grid = [0.71 0.75 0.79];
theme.text = [0.10 0.13 0.17];
theme.muted = [0.29 0.33 0.38];
theme.true = [0.11 0.16 0.22];
theme.pred = [0.82 0.10 0.27];
theme.corr = [0.00 0.40 0.35];
theme.rmse = [0.68 0.32 0.00];
theme.hr = [0.42 0.22 0.68];
end

function view = createView(networkName,configName,sensorIds,labels,maxEpochs,directory)
view = struct("networkName",networkName,"configName",configName,"sensorIds",sensorIds,"labels",labels, ...
    "maxEpochs",maxEpochs,"directory",directory, ...
    "gifFile",fullfile(directory,"training_live.gif"), ...
    "framesDirectory",fullfile(directory,"gif_frames"), ...
    "tag",networkName+"_FRESH_LIVE_"+matlab.lang.makeValidName(configName));
if ~isfolder(view.framesDirectory), mkdir(view.framesDirectory); end
ensureFigure(view);
end

function fig = ensureFigure(view)
fig = findall(groot,"Type","figure","Tag",view.tag);
if isempty(fig)
    fig = figure("Name",view.networkName+" | "+view.configName,"NumberTitle","off", ...
        "Color","white","Tag",view.tag,"InvertHardcopy","off", ...
        "Position",[40 60 1440 850]);
else
    fig = fig(1);
end
end

function styleAxes(ax,theme)
set(ax,"Color",theme.panel,"XColor",theme.muted,"YColor",theme.muted, ...
    "GridColor",theme.grid,"GridAlpha",0.45,"LineWidth",1, ...
    "FontName","Arial","FontSize",11,"Box","off");
grid(ax,"on");
end

function updateView(view,YTrue,YPred,metricsRows,epochNow,stage,displayMetrics)
if nargin<7
    displayMetrics=table();
    if ~isempty(metricsRows), displayMetrics=metricsRows(end,:); end
end
theme = presentationTheme();
fig = ensureFigure(view);
clf(fig);
layout = tiledlayout(fig,3,3,"Padding","compact","TileSpacing","compact");
layout.OuterPosition = [0 0.045 1 0.955];
title(layout,sprintf("%s  |  %s  |  Sensori %s", ...
    view.networkName,strrep(view.configName,"_"," "),mat2str(view.sensorIds)), ...
    "Interpreter","none","Color",theme.text,"FontName","Arial", ...
    "FontSize",20,"FontWeight","bold");
subtitle(layout,sprintf("Epoca %d / %d  |  %s",epochNow,view.maxEpochs,stage), ...
    "Color",theme.muted,"FontSize",12,"Interpreter","none");
tileIds = [1 2 4 5];
for k = 1:min(4,numel(YTrue))
    ax = nexttile(layout,tileIds(k));
    hold(ax,"on");
    time = (0:numel(YTrue{k})-1)/250;
    plot(ax,time,double(YTrue{k}),"Color",theme.true,"LineWidth",1.6);
    plot(ax,time,double(YPred{k}),"Color",theme.pred,"LineWidth",1.6);
    styleAxes(ax,theme);
    values=[double(YTrue{k}(:));double(YPred{k}(:))]; values=values(isfinite(values));
    lo=min([-1.25;values]); hi=max([1.25;values]); pad=.04*(hi-lo);
    ylim(ax,[lo-pad hi+pad]); xlim(ax,[0 4]);
    yline(ax,0,':','HandleVisibility','off','Color',theme.grid);
    title(ax,view.labels(k),"Interpreter","none","Color",theme.text, ...
        "FontSize",11,"FontWeight","bold");
    xlabel(ax,"Tempo [s]","Color",theme.muted);
    ylabel(ax,"ECG centrato / P99","Color",theme.muted);
    if k == 1
        leg = legend(ax,["ECG riferimento","ECG ricostruito"], ...
            "Location","southoutside","Orientation","horizontal");
        set(leg,"TextColor",theme.text,"Color","white","EdgeColor","none");
    end
end
ax = nexttile(layout,3,[2 1]);
axis(ax,[0 1 0 1]); axis(ax,"off");
if isempty(displayMetrics)
    corrMean = NaN; rmseMean = NaN; hrMean = NaN;
else
    corrMean = displayMetrics.testCorrMean(end);
    rmseMean = displayMetrics.testRmseMean(end);
    hrMean = displayMetrics.testHrErrorMeanBpm(end);
end
text(ax,0.05,0.94,"VALIDAZIONE SU SOGGETTI", ...
    "Color",theme.text,"FontSize",15,"FontWeight","bold");
rectangle(ax,"Position",[0.05 0.85 0.90 0.025], ...
    "FaceColor",theme.panel,"EdgeColor",theme.grid);
if epochNow > 0
    rectangle(ax,"Position",[0.05 0.85 0.90*epochNow/view.maxEpochs 0.025], ...
        "FaceColor",theme.corr,"EdgeColor","none");
end
metricText(ax,0.70,"Correlazione media",corrMean,"%.3f",theme.corr);
metricText(ax,0.46,"RMSE medio",rmseMean,"%.4f",theme.rmse);
metricText(ax,0.22,"Errore HR medio [bpm]",hrMean,"%.2f",theme.hr);
if ~isempty(displayMetrics) && ismember('hrValid',displayMetrics.Properties.VariableNames)
    text(ax,0.05,0.055,sprintf('Blocchi HR %d/%d | F1 QRS %.3f | RMSE RR %.1f ms', ...
        displayMetrics.hrValid(end),displayMetrics.validationWindows(end), ...
        displayMetrics.qrsF1(end),displayMetrics.rrRmseMs(end)), ...
        'Color',theme.muted,'FontSize',10);
end
fields = ["testCorrMean","testRmseMean","testHrErrorMeanBpm"];
names = ["Correlazione","RMSE","Errore HR [bpm]"];
colors = [theme.corr;theme.rmse;theme.hr];
for k = 1:3
    ax = nexttile(layout,6+k);
    hold(ax,"on");
    if ~isempty(metricsRows)
        plot(ax,metricsRows.epoch,metricsRows.(fields(k)),"-o", ...
            "Color",colors(k,:),"MarkerFaceColor",colors(k,:), ...
            "MarkerSize",3,"LineWidth",1.6);
    end
    styleAxes(ax,theme);
    xlim(ax,[1 max(2,view.maxEpochs)]);
    if k == 1, ylim(ax,[-1 1]); end
    if k > 1
        lim = ylim(ax); ylim(ax,[0 max(lim(2),0.01)]);
    end
    xlabel(ax,"Epoca reale","Color",theme.muted);
    title(ax,names(k),"Color",colors(k,:),"FontSize",13,"FontWeight","bold");
end
status = annotation(fig,"textbox",[0.015 0.002 0.97 0.023], ...
    "String","Checkpoint reali dopo ogni epoca; HR su blocchi univoci di 20 s. Test mai mostrato durante il training.", ...
    "Interpreter","none","Color",theme.muted,"EdgeColor","none", ...
    "FontName","Arial","FontSize",9,"Margin",0);
setappdata(fig,"liveStatus",status);
setappdata(fig,"progressTick",tic);
drawnow;
end

function metricText(ax,y,label,value,format,color)
text(ax,0.05,y,label,"Color",[0.29 0.33 0.38],"FontSize",12);
if isfinite(value)
    content = sprintf(format,value);
else
    content = "Non disponibile";
end
text(ax,0.05,y-0.085,content,"Color",color,"FontSize",25,"FontWeight","bold");
end

function stop = showProgress(view,info,epoch)
% OutputFcn osservativa: non ferma trainNetwork e non modifica i pesi.
stop = false;
fig = findall(groot,"Type","figure","Tag",view.tag);
if isempty(fig), return; end
fig = fig(1);
tick = getappdata(fig,"progressTick");
if ~isempty(tick) && toc(tick) < 0.5 && info.State == "iteration", return; end
status = getappdata(fig,"liveStatus");
if isempty(status) || ~isgraphics(status), return; end
value = NaN;
if isfield(info,"TrainingLoss") && ~isempty(info.TrainingLoss)
    value = info.TrainingLoss;
end
set(status,"String",sprintf("Epoca %d/%d | Iterazione %d | Loss training %.5f | ECG: ultima epoca completata", ...
    epoch,view.maxEpochs,info.Iteration,value));
setappdata(fig,"progressTick",tic);
drawnow limitrate;
end

function appendFrame(view,epoch,frameNumber,delaySeconds)
fig = ensureFigure(view);
file = fullfile(view.framesDirectory,sprintf("epoch_%03d_frame_%02d.png",epoch,frameNumber));
exportgraphics(fig,file,"Resolution",100,"BackgroundColor","white");
rgb = imread(file);
[indexed,map] = rgb2ind(rgb,256);
if ~isfile(view.gifFile)
    imwrite(indexed,map,view.gifFile,"gif","LoopCount",Inf,"DelayTime",delaySeconds);
else
    imwrite(indexed,map,view.gifFile,"gif","WriteMode","append","DelayTime",delaySeconds);
end
copyfile(file,fullfile(view.directory,"live_preview_latest.png"));
end

function rebuildGif(view)
% Ricrea solo l'export dai PNG gia salvati, mai i risultati scientifici.
frames = dir(fullfile(view.framesDirectory,"epoch_*_frame_*.png"));
if isempty(frames), return; end
[~,order] = sort(string({frames.name})); frames = frames(order);
temporary = string(tempname(view.directory))+".gif";
for k = 1:numel(frames)
    rgb = imread(fullfile(frames(k).folder,frames(k).name));
    [indexed,map] = rgb2ind(rgb,256);
    if k == 1
        imwrite(indexed,map,temporary,"gif","LoopCount",Inf,"DelayTime",0.10);
    else
        imwrite(indexed,map,temporary,"gif","WriteMode","append","DelayTime",0.10);
    end
end
movefile(temporary,view.gifFile,"f");
end

function staticPreview(Y,YPred,rho,outFile,titleText)
theme = presentationTheme();
fig = figure("Name",titleText,"NumberTitle","off","Color","white", ...
    "Position",[70 70 1400 750],"InvertHardcopy","off");
layout = tiledlayout(fig,2,3,"Padding","compact","TileSpacing","compact");
[~,ord] = sort(rho,"descend","MissingPlacement","last");
for k = 1:min(6,numel(ord))
    idx = ord(k); ax = nexttile(layout); hold(ax,"on");
    time = (0:numel(Y{idx})-1)/250;
    plot(ax,time,double(Y{idx}),"Color",theme.true,"LineWidth",1.4);
    plot(ax,time,double(YPred{idx}),"Color",theme.pred,"LineWidth",1.4);
    styleAxes(ax,theme); ylim(ax,[-0.08 1.08]); xlim(ax,[0 4]);
    title(ax,sprintf("Finestra %d | r=%.3f",idx,rho(idx)),"Color",theme.text);
    xlabel(ax,"Tempo [s]"); ylabel(ax,"ECG centrato / P99");
    if k == 1
        legend(ax,"Riferimento","Ricostruito","Location","southoutside", ...
            "TextColor",theme.text,"EdgeColor","none","Color","white");
    end
end
title(layout,titleText,"Interpreter","none","Color",theme.text,"FontSize",18);
drawnow;
exportgraphics(fig,outFile,"Resolution",150,"BackgroundColor","white");
[folder,base] = fileparts(outFile); savefig(fig,fullfile(folder,base+".fig"));
end

function summaryPlot(rows,outFile)
theme = presentationTheme();
fig = figure("Name","RNN2 | Confronto configurazioni","NumberTitle","off", ...
    "Color","white","Position",[40 60 1500 700],"InvertHardcopy","off");
layout = tiledlayout(fig,1,3,"Padding","compact","TileSpacing","compact");
fields = ["testCorrMean","testRmseMean","testHrErrorMeanBpm"];
names = ["Correlazione media","RMSE medio","Errore HR medio [bpm]"];
colors = [theme.corr;theme.rmse;theme.hr];
for k = 1:3
    ax = nexttile(layout); hold(ax,"on");
    values = rows.(fields(k));
    bar(ax,1:height(rows),values,"FaceColor",colors(k,:),"EdgeColor","none");
    styleAxes(ax,theme);
    xticks(ax,1:height(rows)); xticklabels(ax,strrep(rows.configName,"_"," "));
    xtickangle(ax,45); title(ax,names(k),"Color",colors(k,:));
    if k == 1, ylim(ax,[0 1.08]); end
    for i = 1:height(rows)
        if isfinite(values(i))
            text(ax,i,values(i),sprintf(" %.3f",values(i)), ...
                "HorizontalAlignment","center","VerticalAlignment","bottom", ...
                "Color",theme.text,"FontSize",10);
        end
    end
end
title(layout,"RNN2 | Validazione temporale within-subject", ...
    "Color",theme.text,"FontSize",18,"FontWeight","bold");
exportgraphics(fig,outFile,"Resolution",160,"BackgroundColor","white");
[folder,base] = fileparts(outFile); savefig(fig,fullfile(folder,base+".fig"));
end


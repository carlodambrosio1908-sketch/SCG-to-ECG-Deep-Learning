function fig=browsePositionResults(root)
% Load only the newest complete, protocol-matching attempt for each fold.
cfg=positionConfig(root); shared=preparePositionData(root,cfg); plan=positionPlan(shared.names,cfg);
cases=struct([]); sets=[{1:16},num2cell(1:16)];
for network=["RNN1","RNN2","RNN3"]
    for c=1:numel(sets)
        cfg=positionConfig(root,network,sets{c}); expected=positionSignature(root,cfg,shared,plan);
        for f=1:5
            files=dir(fullfile(cfg.OutputRoot,sprintf('FOLD_%02d',f),'attempt_*','result.mat'));
            [~,order]=sort(string({files.folder})); files=files(order);
            for j=numel(files):-1:1
                try
                    saved=load(fullfile(files(j).folder,files(j).name),'signature','trainingComplete','outerTestEvaluated','cases');
                    if saved.trainingComplete&&saved.outerTestEvaluated&&isequaln(expected,saved.signature)
                        cases=[cases,saved.cases]; break; %#ok<AGROW>
                    end
                catch error, warning('Position:Browser','%s',error.message);
                end
            end
        end
    end
end
if isempty(cases)
    fig=figure('Name','Risultati non ancora disponibili','Color','white','Position',[150 150 760 220]);
    uicontrol(fig,'Style','text','Units','normalized','Position',[.05 .2 .9 .6], ...
        'String',{'Nessun training completato in questo nuovo progetto.', ...
        'Il browser mostrera i test OOF dopo il completamento della prima fold.', ...
        'Le preview tecniche senza training non sono risultati scientifici.'}, ...
        'FontSize',13,'BackgroundColor','white'); return;
end
cfg=maioranaAuditConfig(positionConfig(root)); cfg.outputRoot=fullfile(root,'results','browser');
audit=struct('cfg',cfg,'cases',cases);
qrsAuditWrite(fullfile(cfg.outputRoot,'audit_results.mat'),struct('audit',audit));
fig=browseIntraResults(cfg);
end

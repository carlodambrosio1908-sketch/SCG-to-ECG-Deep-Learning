function mixedAggregate(runRoot)
files=dir(fullfile(runRoot,'RNN*','fold_*','evaluation','*.mat')); allRows=table();
for k=1:numel(files)
 saved=load(fullfile(files(k).folder,files(k).name),'subjectRow');
 allRows=[allRows;saved.subjectRow]; %#ok<AGROW>
end
summary=table(); subjectMeans=table();
metrics=["uniqueSampleCorr","uniqueSampleRmse","F1_50ms","F1_25ms","hrMaeBpm","hrCoverage","skillVsZero"];
if ~isempty(allRows)
 allRows=sortrows(allRows,{'network','dataset','subject','fold'});
 qrsAuditWrite(fullfile(runRoot,'subject_metrics_all_folds.csv'),allRows);
 for network=unique(allRows.network)'
  for dataset=unique(allRows.dataset(allRows.network==network))'
   rows=allRows(allRows.network==network & allRows.dataset==dataset,:);
   names=unique(rows.subject); combined=table();
   for subject=names'
    sub=rows(rows.subject==subject,:); one=table(network,dataset,subject,height(sub), ...
     'VariableNames',{'network','dataset','subject','evaluatedModels'});
    for metric=metrics
     values=sub.(metric); one.(metric)=mean(values,'omitnan');
     one.(metric+"_validModels")=sum(isfinite(values));
    end
    combined=[combined;one]; %#ok<AGROW>
   end
   subjectMeans=[subjectMeans;combined]; %#ok<AGROW>
   expected=9; if dataset=="Kaisti", expected=10; elseif dataset=="CEBS", expected=20; end
   required=1; if dataset=="CEBS", required=5; end
   complete=height(combined)==expected && all(combined.evaluatedModels==required);
   for metric=metrics
    values=combined.(metric); finite=values(isfinite(values)); low=NaN; high=NaN;
    if complete && numel(finite)>1
     % Resample people after averaging fold-specific CEBS scores per person.
     state=rng; rng(707,'twister'); samples=finite(randi(numel(finite),numel(finite),2000));
     interval=prctile(mean(samples,1),[2.5 97.5]); rng(state); low=interval(1); high=interval(2);
    end
    one=table(network,dataset,metric,height(combined),expected,height(rows),complete, ...
     numel(finite),mean(values,'omitnan'),std(values,'omitnan'),low,high, ...
     'VariableNames',{'network','dataset','metric','subjectsObserved','subjectsExpected', ...
     'subjectModelEvaluations','complete','validSubjects','mean','subjectSD','CI95low','CI95high'});
    summary=[summary;one]; %#ok<AGROW>
   end
  end
 end
 qrsAuditWrite(fullfile(runRoot,'subject_metrics_fold_mean.csv'),subjectMeans);
 qrsAuditWrite(fullfile(runRoot,'summary.csv'),summary);
end
body="<p>Risultati in elaborazione. Nessuna conclusione finche le 15 reti non sono complete.</p>";
if ~isempty(summary)
 body="<table><thead><tr><th>Rete</th><th>Dataset</th><th>Metrica</th><th>Soggetti</th><th>Media</th><th>IC 95%</th><th>Completo</th></tr></thead><tbody>";
 for k=1:height(summary)
  r=summary(k,:);
  body=body+sprintf('<tr><td>%s</td><td>%s</td><td>%s</td><td>%d/%d</td><td>%.4f</td><td>[%.4f, %.4f]</td><td>%d</td></tr>', ...
   r.network,r.dataset,r.metric,r.subjectsObserved,r.subjectsExpected,r.mean,r.CI95low,r.CI95high,r.complete);
 end
 body=body+"</tbody></table>";
end
html="<!doctype html><html lang='it'><meta charset='UTF-8'><meta http-equiv='refresh' content='60'>"+ ...
 "<title>Risultati training misto</title><style>body{font:16px system-ui;background:#f2f6f7;color:#102936;margin:36px}h1{font-size:30px}table{border-collapse:collapse;background:white;width:100%}td,th{padding:9px;border-bottom:1px solid #d3dee2;text-align:left}th{background:#123948;color:white}p{max-width:1100px;line-height:1.6}a{color:#14687d}</style>"+ ...
 "<h1>Multichannel ACC3 + Kaisti: generalizzazione a CEBS</h1>"+ ...
 "<p><a href='STATO_TRAINING.html'>Stato del lavoro</a> · <a href='summary.csv'>Scarica sintesi</a> · <a href='subject_metrics_all_folds.csv'>Tutte le valutazioni</a></p>"+ ...
 "<p>Training: 9 soggetti Multichannel, ACC3 asse dorsoventrale, e Kaisti 12–21. CEBS: 20 soggetti, solo registrazione basale b, esclusivamente test esterno. Tre architetture, cinque fold per soggetto, 20 epoche. Selezione del checkpoint dalla sola validation sorgente.</p>"+ ...
 "<p>CEBS: le metriche dei cinque modelli sono prima mediate per soggetto; ogni persona conta una volta. Non e un ensemble delle predizioni. I test sorgente sono out-of-fold. Gli intervalli sono bootstrap dei soggetti, condizionati ai modelli addestrati; non misurano tutta l'incertezza del training. Le righe incomplete sono provvisorie.</p>"+ ...
 body+"<p>Riferimenti QRS automatici, non certificati. HR MAE va letto insieme alla copertura HR. Nessuno spostamento o inversione delle predizioni usando ECG di test. ECG target filtrato con la stessa banda legacy 5–30 Hz; normalizzazione del target a scopo di valutazione. Il sensore ACC3 e mantenuto per scelta precedente: questi risultati non costituiscono una selezione indipendente del sensore. Le orientazioni e i lead dei dataset non sono strumentalmente equivalenti.</p></html>";
qrsAuditWrite(fullfile(runRoot,'REPORT_RISULTATI.html'),html);
mixedVisualIndex(runRoot);
end

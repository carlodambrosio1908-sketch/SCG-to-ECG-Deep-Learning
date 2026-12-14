function mixedVisualIndex(runRoot)
% Offline entry point, updated after every epoch and completed test export.
files=dir(fullfile(runRoot,'RNN*','fold_*','attempt_*','training_live.gif')); cards="";
for k=1:numel(files)
 folder=files(k).folder; relative=replace(string(erase(folder,[char(runRoot) filesep])),filesep,'/');
 tokens=split(relative,'/'); epoch=0;
 csv=fullfile(folder,'live_metrics.csv');
 if isfile(csv), rows=readtable(csv); epoch=max(rows.epoch); end
 test="";
 if isfile(fullfile(folder,'SIGNALI_INTERATTIVI.html'))
  test="<p><a href='"+relative+"/SIGNALI_INTERATTIVI.html'>Esplora tutti i segnali di test</a></p>";
 end
 for dataset=["Multichannel","Kaisti","CEBS"]
  if isfile(fullfile(folder,"test_"+dataset+".gif"))
   test=test+"<a class='pill' href='"+relative+"/test_"+dataset+".gif'>GIF test "+dataset+"</a> ";
  end
 end
 if isfile(fullfile(folder,'test_subject_metrics.csv'))
  test=test+"<p><a href='"+relative+"/test_subject_metrics.csv'>Metriche soggetti</a> · "+ ...
   "<a href='"+relative+"/test_blockRows.csv'>HR</a> · <a href='"+relative+"/test_peakRows.csv'>Picchi QRS</a> · "+ ...
   "<a href='"+relative+"/test_rrRows.csv'>RR</a></p>";
 end
 cards=cards+"<article><h2>"+tokens(1)+" · "+replace(tokens(2),'_',' ')+"</h2><p>"+tokens(3)+" · epoche esportate "+epoch+ ...
  "</p><a href='"+relative+"/training_live.gif'><img loading='lazy' src='"+relative+"/training_live.gif' alt='Evoluzione ECG e metriche per epoca'></a>"+ ...
  "<p><a href='"+relative+"/training_live.gif'>Apri GIF training</a> · <a href='"+relative+"/live_preview_latest.png'>Ultima immagine</a> · "+ ...
  "<a href='"+relative+"/live_metrics.csv'>Curve CSV</a></p>"+test+"</article>";
end
if strlength(cards)==0, cards="<p>Le GIF compariranno dopo il primo checkpoint reale.</p>"; end
html="<!doctype html><html lang='it'><meta charset='UTF-8'><meta name='viewport' content='width=device-width,initial-scale=1'><meta http-equiv='refresh' content='45'>"+ ...
 "<title>Risultati misti: GIF e segnali ECG</title><style>*{box-sizing:border-box}body{margin:0;background:#f1f5f7;color:#142d3a;font:16px system-ui}main{max-width:1550px;margin:auto;padding:30px}h1{font-size:30px}p{line-height:1.6}a{color:#126b79}article{background:white;border-radius:14px;padding:20px;box-shadow:0 3px 18px #142d3a0c}article img{width:100%;height:auto;border:1px solid #e2e9ec}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(650px,100%),1fr));gap:24px}.pill{display:inline-block;background:#e8f3f4;padding:7px;border-radius:6px;margin:4px}nav{display:flex;gap:20px;flex-wrap:wrap;margin:20px 0}</style>"+ ...
 "<main><h1>Multichannel ACC3 + Kaisti: GIF e risultati</h1><p>Stesso formato dello studio Multichannel: ECG riferimento in nero, ricostruito in rosso, confronto train/validation e curve per epoca. Le GIF di training usano solo soggetti sorgente. CEBS compare esclusivamente nei risultati dei modelli congelati.</p>"+ ...
 "<nav><a href='REPORT_RISULTATI.html'>Riepilogo numerico</a><a href='STATO_TRAINING.html'>Stato</a><a href='summary.csv'>Sintesi CSV</a><a href='subject_metrics_all_folds.csv'>Tutti i punteggi</a></nav>"+ ...
 "<p>Risultati parziali finche tutti i cinque fold non sono completi. Le GIF recuperate dai checkpoint mostrano le epoche reali disponibili. Le anteprime di test usano le finestre prima e centrale, senza scegliere i casi migliori.</p><div class='grid'>"+cards+"</div></main></html>";
qrsAuditWrite(fullfile(runRoot,'APRI_RISULTATI.html'),html);
[parent,name]=fileparts(runRoot);
redirect="<!doctype html><html lang='it'><meta charset='UTF-8'><meta http-equiv='refresh' content='0;url="+string(name)+"/APRI_RISULTATI.html'><a href='"+string(name)+"/APRI_RISULTATI.html'>Apri GIF e risultati</a></html>";
qrsAuditWrite(fullfile(parent,'APRI_RISULTATI.html'),redirect);
end

function mixedStatus(runRoot,state)
state.updatedUTC=string(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss'Z'"));
qrsAuditWrite(fullfile(runRoot,'status.json'),jsonencode(state,'PrettyPrint',true));
lines=string(jsonencode(state,'PrettyPrint',true));
lines=replace(replace(replace(lines,'&','&amp;'),'<','&lt;'),'>','&gt;');
html="<!doctype html><html lang='it'><meta charset='UTF-8'><meta http-equiv='refresh' content='30'>"+ ...
 "<title>Training misto ACC3 e Kaisti</title><style>body{font:18px system-ui;max-width:1000px;margin:48px auto;padding:20px;background:#10202b;color:#edf5f7}pre{white-space:pre-wrap;background:#183746;padding:24px;border-radius:12px}a{color:#79dbcf}</style>"+ ...
 "<h1>Training misto Multichannel ACC3 + Kaisti</h1><p>CEBS: solo test esterno. Aggiornamento ogni 30 secondi.</p><pre>"+lines+ ...
 "</pre><p><a href='REPORT_RISULTATI.html'>Risultati disponibili</a></p></html>";
qrsAuditWrite(fullfile(runRoot,'STATO_TRAINING.html'),html);
end

function data=mixedLoadData(cfg)
file=fullfile(cfg.Root,'data_cache','prepared_data.mat');
if isfile(file)
 saved=load(file,'data'); data=saved.data;
 assert(isfield(data,'preparationSignature') && data.preparationSignature==mixedCodeSignature(cfg), ...
  'Mixed:StaleData','Code/config changed. Re-run run_00_verifica_dati to rebuild.');
 for s=1:height(data.manifest)
  assert(externalFileHash(data.manifest.sourceFile(s))==data.manifest.sourceSHA256(s),'Mixed:ChangedSource');
  if data.manifest.dataset(s)=="CEBS"
   assert(externalFileHash(fullfile(cfg.CEBSRoot,data.manifest.subject(s)+".hea"))==data.manifest.headerSHA256(s));
  end
 end
else
 data=mixedPrepare(cfg);
end
assert(numel(data.names)==39 && numel(data.X)==2301);
end

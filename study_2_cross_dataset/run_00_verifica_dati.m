root=fileparts(mfilename('fullpath')); cfg=mixedSetup(root);
data=mixedPrepare(cfg);
mixedPreflight(cfg,data);
fprintf('Verifica completata: %d soggetti; CEBS solo test esterno.\n',numel(data.names));

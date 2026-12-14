function data=mixedPrepare(cfg)
names=["sub"+string(cfg.IncludedSubjects(:))+".mat";"sub_"+string(cfg.KaistiSubjects(:))+".txt"; ...
 "b"+compose('%03d',cfg.CEBSSubjects(:))];
datasets=[repmat("Multichannel",9,1);repmat("Kaisti",10,1);repmat("CEBS",20,1)];
data=struct('X',{{}},'Y',{{}},'ids',[],'names',names,'subjectDatasets',datasets,'startTimes',[], ...
 'records',{{}},'manifest',table());
for s=1:numel(names)
 record=mixedReadRecord(datasets(s),names(s),cfg);
 [X,Y,startTimes,flat]=mixedWindows(record,cfg); assert(numel(X)==59&&~any(flat,'all'));
 data.X=[data.X,X]; data.Y=[data.Y,Y]; data.ids=[data.ids,repmat(s,1,numel(X))];
 data.startTimes=[data.startTimes,startTimes(:)']; data.records{s}=record;
 cache=datasets(s)+"_"+regexprep(names(s),'[^A-Za-z0-9_]','_')+".mat";
 subjectName=names(s); save(fullfile(cfg.Root,'data_cache',cache),'record','subjectName'); %#ok<NASGU>
 headerHash="";
 if datasets(s)=="CEBS", headerHash=externalFileHash(fullfile(cfg.CEBSRoot,names(s)+".hea")); end
 row=table(s,datasets(s),names(s),string(record.file),externalFileHash(record.file),headerHash, ...
  record.sourceFs,record.time(1),numel(X),cache,'VariableNames', ...
  {'subjectIndex','dataset','subject','sourceFile','sourceSHA256','headerSHA256','sourceFs','startSeconds','windows','cache'});
 data.manifest=[data.manifest;row]; %#ok<AGROW>
 fprintf('PREPARED %s %s | 59 windows 1x1000\n',datasets(s),names(s));
end
assert(numel(data.X)==39*59&&all(cellfun(@(x)isequal(size(x),[1 1000]),data.X)));
writetable(data.manifest,fullfile(cfg.Root,'manifests','subjects.csv'));
data.preparationSignature=mixedCodeSignature(cfg);
save(fullfile(cfg.Root,'data_cache','prepared_data.mat'),'data','-v7.3');
end

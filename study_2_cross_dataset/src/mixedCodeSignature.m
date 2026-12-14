function [signature,physicalCodeSignature]=mixedCodeSignature(cfg)
files=[dir(fullfile(cfg.Root,'*.m'));dir(fullfile(cfg.Root,'src','*.m')); ...
 dir(fullfile(cfg.Root,'legacy','*.m'));dir(fullfile(cfg.Root,'legacy','third_party','*.m')); ...
 dir(fullfile(cfg.Root,'config','*.json'))];
rows=table();
for k=1:numel(files)
 file=fullfile(files(k).folder,files(k).name);
 rows=[rows;table(string(erase(file,[cfg.Root filesep])),externalFileHash(file), ...
  'VariableNames',{'file','SHA256'})]; %#ok<AGROW>
end
rows=sortrows(rows,'file');
parameters=rmfield(cfg,{'Root','OutputRoot','SourceRoot','DatasetRoot','KaistiRoot','CEBSRoot','FilterFile'});
physicalCodeSignature=qrsAuditHash(struct('parameters',parameters,'code',rows, ...
 'filter',externalFileHash(cfg.FilterFile), ...
 'sourceSamplingMetadata',externalFileHash(fullfile(cfg.DatasetRoot,'list.xlsx'))));
signature=physicalCodeSignature;
registry=fullfile(cfg.Root,'recovery','attempt_allocator_compatibility.mat');
if isfile(registry)
 saved=load(registry,'compatibility');
 assert(isfield(saved,'compatibility')&&saved.compatibility.scope=="attempt_directory_allocation_only_v1", ...
  'Mixed:CompatibilityRegistry','Unrecognized compatibility registry.');
 entries=saved.compatibility.entries;
 matches=string({entries.physicalCodeSignature})==physicalCodeSignature & ...
  string({entries.network})==string(cfg.Network);
 assert(sum(matches)<=1,'Mixed:CompatibilityRegistry','Ambiguous compatibility entry.');
 if any(matches), signature=entries(matches).trainingSignature; end
end
end
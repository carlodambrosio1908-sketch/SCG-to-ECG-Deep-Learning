function cfg=positionConfig(root,network,sensors)
if nargin<1, root=fileparts(mfilename('fullpath')); end
if nargin<2, network="RNN1"; end
if nargin<3, sensors=1:16; end
cfg=intraStudyConfig(root,network);
cfg.SourceProjectRoot=root;
cfg.DatasetRoot=fullfile(fileparts(fileparts(root)),'datasets','local','multichannel');
localPath=getenv('SCG_MULTICHANNEL_ROOT');
if ~isempty(localPath), cfg.DatasetRoot=localPath; end
cfg.Sensor=double(sensors(:)');
assert(~isempty(cfg.Sensor)&&numel(unique(cfg.Sensor))==numel(cfg.Sensor)&&all(ismember(cfg.Sensor,1:16)));
assert(numel(cfg.Sensor)==1||isequal(cfg.Sensor,1:16),'Position:Config','Only ALL16 or one sensor per run.');
cfg.ConfigName="ALL16";
if isscalar(cfg.Sensor), cfg.ConfigName="ACC"+compose('%02d',cfg.Sensor); end
cfg.InputChannels=3*numel(cfg.Sensor); cfg.K=5; cfg.Folds=1:5;
cfg.IncludedSubjects=[2 3 4 5 6 7 11 12 13]; cfg.ExcludedSubjects=[1 8 9 10];
cfg.StudyDesign="subject_5fold_with_separate_validation";
cfg.Version="position_multichannel_17configs_5fold_validation_v1";
cfg.CheckpointRule="max_validation_subject_correlation_then_min_rmse_then_earliest";
cfg.RecoveryVersion=cfg.Network+"_"+cfg.ConfigName+"_"+cfg.Version;
cfg.OutputRoot=fullfile(root,'results',cfg.Network,cfg.ConfigName);
cfg.RequirePreflight=true;
end

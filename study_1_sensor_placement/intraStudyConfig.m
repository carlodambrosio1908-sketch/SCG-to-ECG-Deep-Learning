function cfg=intraStudyConfig(root,network)
if nargin<1, root=fileparts(mfilename('fullpath')); end
if nargin<2, network="RNN1"; end
network=string(network); assert(any(network==["RNN1","RNN2","RNN3"]));
cfg=maioranaGeneralizationConfig(root);
cfg=rmfield(cfg,{'KaistiRoot','ExternalSubjects','ExternalOutputRoot'});
cfg.Network=network; cfg.Optimizer="adam"; cfg.Epochs=20; cfg.BatchSize=4;
cfg.IncludedSubjects=[2 3 4 5 6 7 11 12 13]; cfg.ExcludedSubjects=1;
cfg.StudyDesign="balanced_9split_612"; cfg.K=9; cfg.Folds=1:9;
cfg.EvaluateOuterTest=true; cfg.GradientThreshold=10;
cfg.Version="multichannel_ACC2_intra_no_sub1_centered_v1";
cfg.RecoveryVersion=network+"_"+cfg.Version;
cfg.OutputRoot=fullfile(root,'results',network);
if network=="RNN1"
    cfg.HiddenUnits=24; cfg.FullyConnectedUnits=1;
    cfg.LearningRate=.001; cfg.LearnRateDropPeriod=80; cfg.LearnRateDropFactor=.5;
    cfg.NetworkLabel="RNN1_MAIORANA_CORE_ADAM";
    cfg.Architecture="BiLSTM24/ReLU/dropout0.50/FC1";
else
    cfg.HiddenUnits=[64 32]; cfg.FullyConnectedUnits=16;
    cfg.LearningRate=.0005; cfg.LearnRateDropPeriod=40; cfg.LearnRateDropFactor=.5;
    cfg.NetworkLabel=network+"_DEEP_WORKING";
    cfg.Architecture="BiLSTM64/BiLSTM32/FC16/FC1 deep working";
end
end

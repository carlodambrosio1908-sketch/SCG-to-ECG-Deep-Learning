% Three new networks x five folds; CEBS is evaluated after freezing each model.
root=fileparts(mfilename('fullpath')); mixedSetup(root);
mixedRunStudy(root,"both");

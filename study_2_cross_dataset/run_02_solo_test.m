% Re-evaluate frozen completed models; never train or select on CEBS.
root=fileparts(mfilename('fullpath')); mixedSetup(root);
mixedRunStudy(root,"test");

root=fileparts(mfilename('fullpath')); addpath(root,'-begin');
for network=["RNN1","RNN2","RNN3"]
    files=runPositionStudy(root,network,"both");
end

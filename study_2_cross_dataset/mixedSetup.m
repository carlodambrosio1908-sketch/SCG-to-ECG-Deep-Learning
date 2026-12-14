function cfg=mixedSetup(root)
if nargin<1, root=fileparts(mfilename('fullpath')); end
addpath(root,fullfile(root,'src'),fullfile(root,'legacy'));
cfg=mixedThreeConfig(root);
end

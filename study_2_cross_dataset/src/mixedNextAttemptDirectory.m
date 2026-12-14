function [attempt,number]=mixedNextAttemptDirectory(directory)
% Reserve the next numeric ID without reusing directories or file names.
entries=dir(fullfile(directory,'attempt_*')); numbers=zeros(0,1);
for k=1:numel(entries)
 token=regexp(entries(k).name,'^attempt_(\d+)$','tokens','once');
 if isempty(token), continue; end
 value=str2double(token{1});
 if isfinite(value)&&value>=0&&value==floor(value), numbers(end+1,1)=value; end %#ok<AGROW>
end
number=max([0;numbers])+1;
attempt=fullfile(directory,sprintf('attempt_%03d',number));
while isfolder(attempt)||isfile(attempt)
 number=number+1; attempt=fullfile(directory,sprintf('attempt_%03d',number));
end
end

function rec=externalReadWFDB(headerFile)
% Native reader for uniform, multiplexed WFDB 16/24/32-bit records.
% Unsupported layouts fail explicitly; channels are never fabricated.
lines=splitlines(string(fileread(headerFile))); lines=strip(lines);
lines=lines(strlength(lines)>0 & ~startsWith(lines,'#'));
head=split(lines(1)); head=head(strlength(head)>0);
n=str2double(head(2)); fs=str2double(extractBefore(head(3)+"/",'/')); count=str2double(head(4));
assert(isfinite(n)&&n>0&&numel(lines)>=n+1&&isfinite(fs)&&fs>0,'External:WFDB','Invalid header.');
names=strings(1,n); files=names; units=names; formats=zeros(1,n); offsets=formats;
gain=ones(1,n); base=zeros(1,n);
for k=1:n
 tokens=split(lines(k+1)); tokens=tokens(strlength(tokens)>0);
 assert(numel(tokens)>=9,'External:WFDB','Signal header lacks description.');
 files(k)=tokens(1); formatText=char(tokens(2));
 token=regexp(formatText,'^(\d+)(?:x(\d+))?(?::(-?\d+))?(?:\+(\d+))?$','tokens','once');
 assert(~isempty(token),'External:WFDB','Unsupported signal format.');
 formats(k)=str2double(token{1});
 assert(numel(token)<2||isempty(token{2})||str2double(token{2})==1,'External:WFDB','Multifrequency record unsupported.');
 assert(numel(token)<3||isempty(token{3})||str2double(token{3})==0,'External:WFDB','Skewed record unsupported.');
 if numel(token)>=4 && ~isempty(token{4}), offsets(k)=str2double(token{4}); end
 calibration=split(tokens(3),"/"); numeric=calibration(1); base(k)=str2double(tokens(5));
 if numel(calibration)>1, units(k)=strjoin(calibration(2:end),"/"); end
 if contains(numeric,"(")
  gain(k)=str2double(extractBefore(numeric,"("));
  baseline=extractBetween(numeric,"(",")"); assert(numel(baseline)==1,'External:WFDB','Invalid baseline.');
  base(k)=str2double(baseline);
 else, gain(k)=str2double(numeric);
 end
 names(k)=strjoin(tokens(9:end),' ');
end
assert(numel(unique(files))==1 && numel(unique(formats))==1 && numel(unique(offsets))==1, ...
 'External:WFDB','Use a WFDB toolbox for nonuniform or multifile records.');
assert(all(isfinite(gain)&gain~=0)&all(isfinite(base)));
binary=fullfile(fileparts(headerFile),files(1)); fid=fopen(binary,'rb','ieee-le');
assert(fid>=0,'External:WFDB','Missing WFDB binary.'); cleanup=onCleanup(@()fclose(fid));
fseek(fid,offsets(1),'bof');
switch formats(1)
 case 16, raw=fread(fid,[n count],'int16=>double'); sentinel=-32768;
 case 32, raw=fread(fid,[n count],'int32=>double'); sentinel=-2147483648;
 case 24
  bytes=fread(fid,[3 n*count],'uint8=>double');
  raw=bytes(1,:)+256*bytes(2,:)+65536*bytes(3,:); raw(raw>=8388608)=raw(raw>=8388608)-16777216;
  raw=reshape(raw,n,[]); sentinel=-8388608;
 otherwise, error('External:WFDB','Unsupported WFDB format %d; install/use a compatible WFDB reader.',formats(1));
end
assert(size(raw,2)==count,'External:WFDB','Truncated record.'); raw(raw==sentinel)=NaN;
samples=(raw'-base)./gain;
rec=struct('samples',samples,'fs',fs,'channelNames',names,'units',units,'file',string(binary), ...
 'headerFile',string(headerFile),'header',lines,'durationSeconds',(count-1)/fs);
end

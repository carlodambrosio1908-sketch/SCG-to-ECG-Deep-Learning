function b=maioranaFilterNumerator(file)
% Load the supplied legacy filter once; never redesign or alter coefficients.
persistent identity numerator;
d=dir(file); assert(numel(d)==1,'Maiorana:Filter','File filtro non trovato.');
key=string(file)+"_"+string(d.bytes)+"_"+string(d.datenum);
if isempty(identity)||identity~=key
    fid=fopen(file,'rb'); assert(fid>=0);
    bytes=fread(fid,Inf,'*uint8'); fclose(fid);
    fingerprint=qrsAuditHash(bytes);
    numericFile=fullfile(fileparts(file),'Maiorana_FIR_numerico.mat');
    cached=struct();
    if isfile(numericFile), cached=load(numericFile); end
    if isfield(cached,'sourceFingerprint')&&cached.sourceFingerprint==fingerprint
        numerator=cached.Numerator;
    else
        % Legacy filter-design metadata is not needed at inference/training.
        s=load(file,'Filter_5_30_800Hz');
        assert(isfield(s,'Filter_5_30_800Hz'),'Maiorana:Filter','Filtro originale assente.');
        numerator=double(s.Filter_5_30_800Hz.Numerator);
        qrsAuditWrite(numericFile,struct('Numerator',numerator,'sourceFingerprint',fingerprint));
    end
    assert(isvector(numerator)&&numel(numerator)>1&&all(isfinite(numerator)));
    identity=key;
end
b=numerator;
end

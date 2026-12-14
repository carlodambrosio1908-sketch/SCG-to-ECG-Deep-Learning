function rec=readCrossDatasetRecord(dataset,name,cfg)
% Dataset adapter; the supplied Maiorana FIR runs at its original 800 Hz.
dataset=string(dataset); name=string(name);
if dataset=="Multichannel"
    file=fullfile(cfg.DatasetRoot,name); raw=load(file);
    cells=readcell(fullfile(cfg.DatasetRoot,'list.xlsx'),'Sheet',1);
    header=string(cells(1,:)); subcol=find(header=="sub_nr",1);
    number=str2double(regexp(name,'\d+','match','once'));
    rows=find(cellfun(@(v)isnumeric(v)&&isscalar(v)&&isequal(v,number),cells(:,subcol)));
    assert(numel(rows)==1,'Cross:Metadata','Missing or ambiguous metadata for %s.',name);
    r=rows(1); formation=vectorCell(cells{r,find(header=="formation",1)});
    assert(numel(formation)==16 && isequal(sort(formation),1:16),'Cross:Formation','Invalid formation.');
    sensors=double(cfg.Sensor(:)');
    assert(~isempty(sensors)&&numel(unique(sensors))==numel(sensors)&&all(ismember(sensors,1:16)));
    physical=formation(sensors); fields=strings(1,numel(sensors));
    scg=zeros(size(raw.ECG_1_1,1),3*numel(sensors));
    for sensorIndex=1:numel(sensors)
        channel=physical(sensorIndex);
        if channel<=8, field=sprintf('SCG_1_%d',channel); else, field=sprintf('SCG_2_%d',channel-8); end
        values=double(raw.(field)); assert(isequal(size(values),[size(scg,1),3]));
        scg(:,3*(sensorIndex-1)+(1:3))=values; fields(sensorIndex)=field;
    end
    recommendedLead=cells{r,find(header=="good_ecg",1)};
    assert(isnumeric(recommendedLead)&&any(recommendedLead==[2 3]), ...
        'Cross:ECGLead','Recording not included in the validated cohort: %s.',name);
    lead=cfg.FixedECGLead; assert(lead==3,'Cross:ECGLead','This protocol reconstructs lead III for everyone.');
    samples=[double(raw.ECG_1_1(:,lead)),scg]; matFs=double(raw.FS);
    sourceFs=double(cells{r,find(header=="FS",1)});
    assert(cfg.SamplingPolicy=="authors_xlsx"&&sourceFs==500,'Cross:Fs','Unexpected author metadata.');
    if sourceFs~=matFs
        assert(any(number==[12 13])&&matFs==1000,'Cross:Fs','Unreviewed MAT/XLSX sampling conflict.');
        warning('Cross:SamplingConflict', ...
            '%s: MAT FS=%g vs author XLSX FS=%g. Applying authors Pre_processing.m policy.',name,matFs,sourceFs);
    end
    % Raw hardware channels are swapped and inverted by the original authors.
    transform=kron(eye(numel(sensors)),[0 -1 0;-1 0 0;0 0 -1]);
    axisText="Multichannel: X=-raw2, Y=-raw1, Z=-raw3 (original author convention)";
    lx=vectorCell(cells{r,find(header=="locx",1)});
    ly=vectorCell(cells{r,find(header=="locy",1)});
    metadata=struct('sensor',sensors,'physicalChannel',fields,'formation',formation, ...
        'ecgLead',lead,'recommendedECGLead',recommendedLead,'matFs',matFs, ...
        'metadataFs',sourceFs,'samplingPolicy',cfg.SamplingPolicy, ...
        'locxMm',lx(cfg.Sensor),'locyMm',ly(cfg.Sensor),'posture',"supine");
else
    sensors=1;
    assert(dataset=="Kaisti",'Cross:Dataset','Unknown dataset.');
    file=fullfile(cfg.KaistiRoot,name); fid=fopen(file,'r');
    assert(fid>=0,'Cross:File','Cannot open %s.',file); cleanup=onCleanup(@()fclose(fid));
    lines=strings(0,1);
    while ~feof(fid)
        lines(end+1,1)=string(fgetl(fid)); %#ok<AGROW>
        if strip(lines(end))=="[DATA]", break; end
        assert(numel(lines)<200,'Cross:Header','No DATA marker.');
    end
    assert(lines(end)=="[DATA]",'Cross:Header','Missing DATA marker.');
    token=regexp(strjoin(lines,newline),'Sample rate\s*=\s*([\d.]+)\s*Hz','tokens','once');
    assert(~isempty(token),'Cross:Fs','Sampling rate missing.'); sourceFs=str2double(token{1});
    clear cleanup;
    numericSignals=readmatrix(file,'FileType','text','NumHeaderLines',numel(lines));
    countToken=regexp(strjoin(lines,newline),'Sensor count\s*=\s*(\d+)','tokens','once');
    assert(~isempty(countToken)&&size(numericSignals,2)==str2double(countToken{1})&&size(numericSignals,2)>=7, ...
        'Cross:Columns','Numeric columns must match the declared sensor count.');
    for axis=1:3
        expected="Signal"+string(axis+1)+": acc"+string(char('X'+axis-1));
        assert(any(startsWith(strip(lines),expected)),'Cross:Axes','Unexpected source column order.');
    end
    samples=double(numericSignals(:,1:4));
    transform=diag([-1 -1 1]);
    axisText="Kaisti: X=-accX, Y=-accY, Z=accZ; GCG excluded";
    metadata=struct('sensor',1,'physicalChannel',"accX/accY/accZ",'ecgLead',"source ECG", ...
        'locxMm',NaN,'locyMm',NaN,'posture',"see source header",'header',lines, ...
        'sourceColumns',size(numericSignals,2),'ignoredColumns',5:size(numericSignals,2));
end
assert(isfinite(sourceFs)&&sourceFs>2*35 && mod(size(samples,2)-1,3)==0,'Cross:Data','Invalid fs/channels.');
rec=struct('dataset',dataset,'name',name,'file',string(file),'sourceFs',sourceFs, ...
    'fs',cfg.Fs,'metadata',metadata,'axisTransform',transform,'axisText',axisText);
rec.raw=samples; rec.rawTime=(0:size(samples,1)-1)'/sourceFs;
rec.missingFraction=mean(~isfinite(samples),1);
for c=1:size(samples,2)
    good=find(isfinite(samples(:,c)));
    assert(numel(good)>1,'Cross:Missing','Empty channel %d.',c);
    bad=find(~isfinite(samples(:,c)));
    samples(bad,c)=interp1(good,samples(good,c),bad,'linear','extrap');
end
oriented=[samples(:,1),samples(:,2:end)*transform'];
if dataset=="Multichannel"
    oriented(:,1)=oriented(:,1)*(4/(2^23-1))*1e3;
    oriented(:,2:end)=oriented(:,2:end)*(3.9e-3);
end
rec.oriented=oriented;
rec.orientedTime=(0:size(oriented,1)-1)'/sourceFs;
[p,q]=rat(cfg.OriginalFs/sourceFs,1e-8);
if p~=q, oriented=resample(oriented,p,q); end
assert(size(oriented,1)>800+cfg.OriginalFs*cfg.WindowSeconds);
oriented=oriented(400:end-400,:); % Same indexing as the provided script.
rec.firstSourceTime=399/cfg.OriginalFs;
b=maioranaFilterNumerator(cfg.FilterFile);
assert(all(isfinite(b))&&numel(b)>1);
filtered=filtfilt(b,1,oriented);
filtered=resample(filtered,cfg.Fs,cfg.OriginalFs);
assert(all(isfinite(filtered),'all'),'Maiorana:Filter','Campioni non finiti.');
rec.filtered=filtered;
rec.time=rec.firstSourceTime+(0:size(filtered,1)-1)'/cfg.Fs;
rec.duration=rec.time(end)-rec.time(1);
rec.channelNames="ECG";
for sensorIndex=1:numel(sensors)
    rec.channelNames=[rec.channelNames,"ACC"+compose('%02d',sensors(sensorIndex))+[" X"," Y"," Z"]]; %#ok<AGROW>
end
rec.flatChannels=(max(filtered,[],1)-min(filtered,[],1))<=eps;
if any(rec.missingFraction>.01)||any(rec.flatChannels)
    warning('Cross:Quality','%s: missing >1%% or flat channel. Inspect before training.',name);
end
end

function v=vectorCell(x)
if isnumeric(x), v=double(x(:))'; else, v=sscanf(char(string(x)),'%f')'; end
end

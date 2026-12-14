function source=mixedSourceData(data)
% Pass only source records to training/validation code. External targets absent.
idx=find(data.ids<=19); source=data;
source.X=data.X(idx); source.Y=data.Y(idx); source.ids=data.ids(idx);
source.startTimes=data.startTimes(idx); source.names=data.names(1:19);
source.subjectDatasets=data.subjectDatasets(1:19); source.records=data.records(1:19);
source.manifest=data.manifest(1:19,:);
assert(~any(source.subjectDatasets=="CEBS") && max(source.ids)==19);
end

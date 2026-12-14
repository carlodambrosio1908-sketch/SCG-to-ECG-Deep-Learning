function [indices,quota]=mixedTrainingIndices(data,plan,cfg)
% Fixed subject-stratified subsample, equal source quotas, no outcome selection.
state=rng; cleanup=onCleanup(@()rng(state)); %#ok<NASGU>
rng(cfg.Seed+100*plan.fold,'twister');
counts=zeros(1,2); sources=["Multichannel","Kaisti"];
for d=1:2
 subjects=plan.train(data.subjectDatasets(plan.train)==sources(d));
 counts(d)=sum(ismember(data.ids,subjects));
end
quota=cfg.BatchSize*floor(min(counts)/cfg.BatchSize); indices=[];
for d=1:2
 subjects=plan.train(data.subjectDatasets(plan.train)==sources(d));
 allocations=repmat(floor(quota/numel(subjects)),1,numel(subjects));
 extras=randperm(numel(subjects),mod(quota,numel(subjects)));
 allocations(extras)=allocations(extras)+1;
 for j=1:numel(subjects)
  available=find(data.ids==subjects(j));
  assert(allocations(j)>0 && allocations(j)<=numel(available));
  indices=[indices,available(randperm(numel(available),allocations(j)))]; %#ok<AGROW>
 end
end
indices=indices(randperm(numel(indices)));
assert(numel(indices)==2*quota && mod(numel(indices),cfg.BatchSize)==0);
assert(isequal(sort(unique(data.ids(indices))),sort(plan.train)));
assert(~any(data.subjectDatasets(data.ids(indices))=="CEBS"));
end

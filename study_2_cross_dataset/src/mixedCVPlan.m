function plan=mixedCVPlan(cfg)
% One out-of-fold source test per subject; validation has one of each source.
assert(cfg.K==5 && cfg.CEBSRole=="external_test_only");
state=rng; cleanup=onCleanup(@()rng(state)); %#ok<NASGU>
rng(cfg.Seed,'twister'); mc=randperm(9); ka=9+randperm(10);
groups=cell(5,1); offsets=[0 2 4 6 8 9];
for f=1:5
 groups{f}=[mc(offsets(f)+1:offsets(f+1)),ka(2*f-1:2*f)];
end
for f=1:5
 next=groups{mod(f,5)+1};
 validation=[next(find(next<=9,1)),next(find(next>=10,1))];
 train=setdiff(1:19,[groups{f},validation]);
 plan(f)=struct('fold',f,'train',train,'validation',validation, ...
  'test',groups{f},'external',20:39); %#ok<AGROW>
 assert(isempty(intersect(train,[validation,groups{f},20:39])));
 assert(isempty(intersect(validation,groups{f})));
 assert(isequal(sort([train,validation,groups{f}]),1:19));
end
assert(isequal(sort([plan.test]),1:19));
end

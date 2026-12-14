function plan=positionPlan(names,cfg)
names=string(names(:));
assert(isequal(names,"sub"+string(cfg.IncludedSubjects(:))+".mat"));
state=rng; cleanup=onCleanup(@()rng(state)); %#ok<NASGU>
rng(cfg.Seed,'twister'); order=randperm(9); edges=[1 3 5 7 9 10];
plan=repmat(struct('fold',0,'train',[],'validation',[],'test',[], ...
    'names',names,'seed',cfg.Seed),1,5); usedValidation=[];
for f=1:5
    test=order(edges(f):edges(f+1)-1);
    eligible=order(~ismember(order,test));
    candidate=eligible(~ismember(eligible,usedValidation));
    validation=candidate(1); usedValidation(end+1)=validation; %#ok<AGROW>
    train=order(~ismember(order,[test validation]));
    plan(f)=struct('fold',f,'train',train,'validation',validation,'test',test, ...
        'names',names,'seed',cfg.Seed); %#ok<AGROW>
    assert(isempty(intersect(train,test))&&isempty(intersect(train,validation)) ...
        &&isempty(intersect(validation,test))&&numel(train)+1+numel(test)==9);
end
assert(isequal(sort([plan.test]),1:9),'Position:OOF','Every subject must be tested exactly once.');
end

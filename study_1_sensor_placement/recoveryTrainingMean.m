function value=recoveryTrainingMean(data,indices)
% Constant baseline estimated solely from unique training samples.
sumY=0; count=0;
for s=unique(data.ids(indices))
    ix=indices(data.ids(indices)==s); L=numel(data.Y{ix(1)});
    [first,last,starts]=qrsAuditOwnership(data.startTimes(ix),L,250);
    for j=1:numel(ix)
        local=(first(j):last(j))-starts(j)+1;
        sumY=sumY+sum(data.Y{ix(j)}(local)); count=count+numel(local);
    end
end
value=sumY/count;
end

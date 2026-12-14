function row=selectSourceCheckpoint(history)
% Prespecified SOURCE validation only: macro Pearson, then RMSE, then epoch.
valid=isfinite(history.testCorrMean)&isfinite(history.testRmseMean);
assert(any(valid),'Common:Checkpoint','No finite source validation metrics.');
ordered=sortrows(history(valid,:),{'testCorrMean','testRmseMean','epoch'}, ...
    {'descend','ascend','ascend'});
row=ordered(1,:);
end

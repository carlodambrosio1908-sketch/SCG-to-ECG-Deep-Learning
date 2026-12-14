function row=recoverySignalMetrics(Y,P,ids,trainingMean,times,fs)
% Unique samples, equal subject weighting; flat forecasts get r=0.
assert(numel(Y)==numel(P)&&numel(Y)==numel(ids));
metrics=zeros(numel(unique(ids)),5); subjects=unique(ids);
for s=1:numel(subjects)
    ix=find(ids==subjects(s)); L=numel(Y{ix(1)});
    [first,last,starts]=qrsAuditOwnership(times(ix),L,fs);
    y=zeros(1,last(end)); z=y;
    for j=1:numel(ix)
        target=double(Y{ix(j)}); prediction=double(P{ix(j)});
        assert(isequal(size(target),size(prediction))&&all(isfinite(prediction),'all'));
        local=(first(j):last(j))-starts(j)+1;
        y(first(j):last(j))=target(local); z(first(j):last(j))=prediction(local);
    end
    c=0; if std(z)>1e-12, c=corr(y(:),z(:)); end
    mse=mean((y-z).^2); baseline=mean((y-trainingMean).^2);
    metrics(s,:)=[c,sqrt(mse),std(z)/std(y),sqrt(baseline),1-mse/baseline];
end
m=mean(metrics,1);
row=struct('corr',m(1),'rmse',m(2),'stdRatio',m(3),'baselineRmse',m(4),'skill',m(5));
end

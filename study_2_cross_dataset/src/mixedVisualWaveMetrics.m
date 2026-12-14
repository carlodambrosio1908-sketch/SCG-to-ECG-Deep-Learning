function score=mixedVisualWaveMetrics(Y,P,ids,times,fs)
% Unique covered samples, including disjoint blocks from training subsampling.
subjects=unique(ids); rs=zeros(1,numel(subjects)); errors=rs;
for k=1:numel(subjects)
 idx=find(ids==subjects(k)); [~,order]=sort(times(idx)); idx=idx(order);
 breaks=[1,find(diff(times(idx))*fs>numel(Y{idx(1)})+1e-5)+1,numel(idx)+1];
 y=[]; p=[];
 for block=1:numel(breaks)-1
  at=idx(breaks(block):breaks(block+1)-1);
  [first,last,starts]=qrsAuditOwnership(times(at),numel(Y{at(1)}),fs);
  for j=1:numel(at)
   local=(first(j):last(j))-starts(j)+1;
   y=[y,double(Y{at(j)}(local))]; p=[p,double(P{at(j)}(local))]; %#ok<AGROW>
  end
 end
 rs(k)=-1;
 if std(p)>eps, c=corrcoef(y,p); rs(k)=c(1,2); end
 errors(k)=sqrt(mean((y-p).^2));
end
score=struct('correlation',mean(rs),'normalizedRMSE',mean(errors));
end

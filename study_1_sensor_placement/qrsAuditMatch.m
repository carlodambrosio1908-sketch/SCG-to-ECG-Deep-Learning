function pairs = qrsAuditMatch(a,b,tolerance)
% Maximum-cardinality ordered matching; ties minimize total timing error.
a = double(a(:)); b = double(b(:));
validateattributes(tolerance,{'numeric'},{'scalar','finite','nonnegative'});
assert(all(isfinite(a)) && all(isfinite(b)) && all(diff(a)>0) && all(diff(b)>0), ...
    'QrsAudit:Peaks','Peak times must be finite, sorted and unique.');
n = numel(a); m = numel(b);
counts = zeros(n+1,m+1); costs = counts; action = zeros(n+1,m+1,'uint8');
for i = 1:n
    for j = 1:m
        c = [counts(i,j+1),counts(i+1,j),-Inf];
        e = [costs(i,j+1),costs(i+1,j),Inf];
        if abs(a(i)-b(j)) <= tolerance
            c(3) = counts(i,j)+1; e(3) = costs(i,j)+abs(a(i)-b(j));
        end
        choices = find(c==max(c)); [~,best] = min(e(choices)); k = choices(best);
        counts(i+1,j+1) = c(k); costs(i+1,j+1) = e(k); action(i+1,j+1) = k;
    end
end
pairs = zeros(counts(end,end),2); position = size(pairs,1); i = n; j = m;
while i>0 && j>0
    k = action(i+1,j+1);
    if k==3
        pairs(position,:) = [i j]; position = position-1; i=i-1; j=j-1;
    elseif k==1, i=i-1;
    else, j=j-1;
    end
end
end

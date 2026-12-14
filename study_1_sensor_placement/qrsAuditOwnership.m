function [first,last,starts] = qrsAuditOwnership(startTimes,L,fs)
% Nearest-window-center ownership: each sample/beat belongs to one window.
t = double(startTimes(:));
assert(~isempty(t) && all(isfinite(t)) && all(diff(t)>0),'QrsAudit:Time','Invalid window times.');
starts = round((t-t(1))*fs)+1;
assert(max(abs((t-t(1))*fs-(starts-1)))<1e-4,'QrsAudit:Grid','Times off sample grid.');
if numel(starts)>1
    assert(all(diff(starts)<=L),'QrsAudit:Gaps','Windows have uncovered gaps.');
end
centers = starts+(L-1)/2;
boundaries = floor((centers(1:end-1)+centers(2:end))/2);
first = [starts(1);boundaries+1]; last = [boundaries;starts(end)+L-1];
assert(all(first>=starts) && all(last<=starts+L-1) && all(first<=last));
assert(all(first(2:end)==last(1:end-1)+1));
end

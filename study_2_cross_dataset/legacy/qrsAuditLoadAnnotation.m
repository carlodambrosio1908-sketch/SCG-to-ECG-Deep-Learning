function [peaks,reviewed,file,status]=qrsAuditLoadAnnotation(a,cfg)
peaks=a.automaticReferencePeaks; reviewed=[]; file=""; status="automatic_not_certified";
files=dir(fullfile(cfg.annotationRoot,a.referenceKey+"_*.mat"));
if isempty(files), return; end
[~,order]=sort(string({files.name})); files=files(order);
file=string(fullfile(files(end).folder,files(end).name)); saved=load(file,'annotation'); v=saved.annotation;
assert(v.referenceKey==a.referenceKey && v.subject==a.subject && v.dataset==a.dataset);
peaks=double(v.peaks(:)); reviewed=double(v.reviewedWindows(:));
assert(all(isfinite(peaks)) && all(peaks==round(peaks)) && all(diff(peaks)>0) ...
    && all(peaks>=1) && all(peaks<=a.ownedLast(end)));
assert(all(ismember(reviewed,1:numel(a.Y))));
status="partially_manually_reviewed";
if numel(unique(reviewed))==numel(a.Y), status="fully_manually_reviewed"; end
end

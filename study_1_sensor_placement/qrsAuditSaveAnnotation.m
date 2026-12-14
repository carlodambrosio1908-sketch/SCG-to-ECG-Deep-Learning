function file=qrsAuditSaveAnnotation(a,peaks,k,reviewer,reason,cfg)
% Versioned changes with a window-level conflict check, never edited models.
assert(isscalar(k) && ismember(k,1:numel(a.Y)));
assert(strlength(strip(string(reviewer)))>0 && strlength(strip(string(reason)))>0);
peaks=double(peaks(:));
assert(all(isfinite(peaks)) && all(peaks==round(peaks)) && all(diff(peaks)>0) ...
    && all(peaks>=1) && all(peaks<=a.ownedLast(end)));
if ~isfolder(cfg.annotationRoot), mkdir(cfg.annotationRoot); end
[merged,reviewed,previousFile]=qrsAuditLoadAnnotation(a,cfg);
owned=@(p)p(p>=a.ownedFirst(k)&p<=a.ownedLast(k));
assert(isequal(owned(merged),owned(a.referencePeaks)), ...
    'QrsAudit:ReferenceConflict','This window was changed by another editor. Reopen before saving.');
merged=merged(merged<a.ownedFirst(k) | merged>a.ownedLast(k));
merged=sort([merged(:);owned(peaks)]);
reviewed=unique([reviewed(:);k]); stamp=string(datetime('now','Format','yyyyMMdd_HHmmss_SSSSSS'));
exposure="prior_prediction_exposure_unknown";
if isfield(a,'reviewEntryPoint'), exposure=string(a.reviewEntryPoint); end
annotation=struct('referenceKey',a.referenceKey,'dataset',a.dataset,'subject',a.subject, ...
    'peaks',merged,'reviewedWindows',reviewed,'reviewer',string(reviewer), ...
    'reason',string(reason),'created',stamp,'editedWindow',k, ...
    'predictionVisibleInEditor',false,'predictionExposure',exposure, ...
    'fs',a.fs,'sourceFile',a.referenceCheck.sourceFile,'previousVersion',previousFile);
file=fullfile(cfg.annotationRoot,a.referenceKey+"_"+stamp+".mat");
assert(~isfile(file),'QrsAudit:AnnotationVersion','Annotation timestamp collision; retry saving.');
qrsAuditWrite(file,struct('annotation',annotation));
end

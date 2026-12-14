function rec=externalReferenceRecord(cfg,subject)
p=load(cfg.RecordCacheFile,'record','subjectName'); assert(string(p.subjectName)==string(subject)); rec=p.record;
end

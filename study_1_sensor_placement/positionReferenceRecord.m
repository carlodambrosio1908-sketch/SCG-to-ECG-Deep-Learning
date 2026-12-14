function rec=positionReferenceRecord(cfg,subject)
data=preparePositionData(cfg.Root,cfg); s=find(data.names==subject,1); assert(~isempty(s));
rec=data.records{s}; channels=reshape(3*(cfg.Sensor(:)'-1)+(1:3)',1,[]);
rec.filtered=rec.filtered(:,[1 channels+1]);
rec.axisTransform=kron(eye(numel(cfg.Sensor)),[0 -1 0;-1 0 0;0 0 -1]);
rec.metadata.sensor=cfg.Sensor; rec.metadata.physicalChannel=rec.metadata.physicalChannel(cfg.Sensor);
rec.metadata.locxMm=rec.metadata.locxMm(cfg.Sensor); rec.metadata.locyMm=rec.metadata.locyMm(cfg.Sensor);
end

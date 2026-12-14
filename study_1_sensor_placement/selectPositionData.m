function part=selectPositionData(data,sensors)
channels=reshape(3*(sensors(:)'-1)+(1:3)',1,[]);
part=rmfield(data,'records'); part.X=cellfun(@(x)x(channels,:),data.X,'UniformOutput',false);
part.channelRows=channels;
assert(all(cellfun(@(x)isequal(size(x),[numel(channels),1000]),part.X)));
end

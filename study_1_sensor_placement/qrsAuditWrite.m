function qrsAuditWrite(file,payload)
% Atomic MAT/CSV/UTF-8 text output; never touch source result directories.
file=char(file);
folder = fileparts(file); if ~isfolder(folder), mkdir(folder); end
[~,~,ext] = fileparts(file); tmp = [tempname(folder) ext];
cleanup = onCleanup(@()removeTemp(tmp));
if istable(payload)
    writetable(payload,tmp);
elseif isstruct(payload)
    save(tmp,'-struct','payload','-v7.3');
else
    fid = fopen(tmp,'w','n','UTF-8'); assert(fid>=0,'QrsAudit:Write','Cannot open output.');
    closeFile = onCleanup(@()fclose(fid)); fprintf(fid,'%s',char(payload)); clear closeFile;
end
[ok,message] = movefile(tmp,file,'f'); assert(ok,'QrsAudit:Write','%s',message);
clear cleanup;
end
function removeTemp(file)
if isfile(file), delete(file); end
end

function externalWriteJSON(file,value)
folder=fileparts(file); if ~isfolder(folder), mkdir(folder); end
fid=fopen(file,'w','n','UTF-8'); assert(fid>=0,'External:Write','Cannot write %s.',file);
cleanup=onCleanup(@()fclose(fid)); fprintf(fid,'%s',jsonencode(value,'PrettyPrint',true));
end

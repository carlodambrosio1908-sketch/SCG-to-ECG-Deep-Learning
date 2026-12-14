function hash=externalFileHash(file)
fid=fopen(file,'rb'); assert(fid>=0,'External:File','Cannot read %s.',file);
cleanup=onCleanup(@()fclose(fid)); digest=java.security.MessageDigest.getInstance('SHA-256');
while ~feof(fid), digest.update(fread(fid,1048576,'*uint8')); end
hash=lower(string(reshape(dec2hex(typecast(digest.digest(),'uint8'),2)',1,[])));
end

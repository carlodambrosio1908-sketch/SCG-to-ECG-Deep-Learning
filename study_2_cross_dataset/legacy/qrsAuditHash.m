function h = qrsAuditHash(value)
% SHA-256 over MATLAB's serialized value, including dimensions and type.
digest = java.security.MessageDigest.getInstance('SHA-256');
digest.update(getByteStreamFromArray(value));
h = lower(string(reshape(dec2hex(typecast(digest.digest(),'uint8'),2)',1,[])));
end

function key = Digest(text,files)
%DIGEST Hash a UTF-8 configuration and ordered file digests, without timestamps.
if nargin<2, files={}; end
m=java.security.MessageDigest.getInstance('SHA-256');
m.update(unicode2native(text,'UTF-8'));
for i=1:numel(files)
    f=fopen(files{i},'rb'); assert(f>=0,'Simulation:Digest:Missing','Missing fingerprint input: %s',files{i});
    c=onCleanup(@() fclose(f));
    h=java.security.MessageDigest.getInstance('SHA-256');
    meta=dir(files{i});remaining=meta.bytes;
    while remaining>0
        count=min(1048576,remaining);
        [b,n]=fread(f,count,'*uint8');
        assert(n==count && isempty(ferror(f)),'Simulation:Digest:Read','Fingerprint read failed.');
        h.update(b);remaining=remaining-n;
    end
    m.update(h.digest()); clear c
end
key=lower(reshape(dec2hex(typecast(m.digest(),'uint8'),2).',1,[]));
end

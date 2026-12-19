function h = FileSHA256(file)
%FILESHA256 Standard raw-byte SHA-256 in lowercase hex (same as sha256sum).
% Distinct from simulation.Digest, which is a domain-separated content digest.
m = java.security.MessageDigest.getInstance('SHA-256');
f = fopen(file, 'rb'); assert(f >= 0, 'Simulation:FileSHA256:Missing', 'Cannot read %s.', file);
c = onCleanup(@() fclose(f));
meta = dir(file); remaining = meta.bytes;
while remaining > 0
    count = min(1048576, remaining);
    [b, n] = fread(f, count, '*uint8');
    assert(n == count && isempty(ferror(f)), 'Simulation:FileSHA256:Read', 'Read failed.');
    m.update(b); remaining = remaining - n;
end
h = lower(reshape(dec2hex(typecast(m.digest(), 'uint8'), 2).', 1, []));
end

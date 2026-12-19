function v=VerifyExperiment(id,mode)
%VERIFYEXPERIMENT Integrity and provenance classification of a stored experiment.
% mode 'Full' (default) re-hashes Result.mat; 'Fast' trusts manifest fields only.
% Integrity covers the documented content digest and, where recorded, the raw
% SHA-256. Scientific compatibility is only claimed when the stored scientific
% fingerprint matches the current numerical chain; legacy experiments remain
% loadable and analysable but are classified playback-only for new computation.
if nargin<2,mode='Full';end
id=char(id);
w=simulation.Registry('where',id);
p=fullfile(w.Path,'Manifest.json');
assert(isfile(p) && ~isfile(fullfile(w.Path,'Failed.json')), ...
    'Simulation:Load:Incomplete','Branch is missing, incomplete or failed.');
m=jsondecode(fileread(p));
f=fullfile(w.Path,'Result.mat');
v=struct('ID',id,'Path',w.Path,'Scope',w.Scope,'Name',w.Name, ...
    'IntegrityOK',true,'RawSHA256','','HashConvention','', ...
    'ScientificallyVerified',false,'Compatibility','playback-only', ...
    'FingerprintKind','legacy','Why','');
if isfield(m,'SHA256Convention') && ~isempty(m.SHA256Convention),v.HashConvention=m.SHA256Convention;end
if isfield(m,'ResultFileSHA256') && ~isempty(m.ResultFileSHA256),v.RawSHA256=m.ResultFileSHA256;end
if strcmp(mode,'Full')
    ok=isfile(f) && strcmp(m.SHA256,simulation.Digest('Result',{f}));
    if ok && ~isempty(v.RawSHA256),ok=strcmpi(v.RawSHA256,simulation.FileSHA256(f));end
    v.IntegrityOK=ok;
end
if isfield(m,'FingerprintKind') && ~isempty(m.FingerprintKind),v.FingerprintKind=m.FingerprintKind;end
if isfield(m,'Config') && isfield(m,'Fingerprint')
    try
        cur=simulation.Fingerprint(m.Config);
        v.ScientificallyVerified=strcmp(m.Fingerprint,cur);
        if ~v.ScientificallyVerified
            eq=simulation.VerifiedEquivalent();
            for i=1:numel(eq)
                if strcmp(m.Fingerprint,eq(i).OldKey) && strcmp(cur,eq(i).NewKey)
                    v.ScientificallyVerified=true;
                    v.Compatibility='verified-equivalent code state';
                    v.Why=['The recorded scientific fingerprint names a predecessor code state verified ' ...
                        'numerically equivalent to the current chain (registry entry bound to this exact ' ...
                        'code state; evidence recorded in simulation.VerifiedEquivalent). The original ' ...
                        'fingerprint and results are preserved unchanged.'];
                    break
                end
            end
        end
    catch
        v.ScientificallyVerified=false;
    end
end
% Failed artifact integrity can never yield a verified classification: the
% stored bytes are then not the recorded experiment at all.
if ~v.IntegrityOK
    v.ScientificallyVerified=false;
    v.Compatibility='integrity-failed';
    v.Why=['Artifact integrity check failed: the stored Result.mat does not match its recorded ' ...
        'content digests. The recorded experiment cannot be verified and must not be used for ' ...
        'new computation.'];
end
if strcmp(v.Scope,'archive')
    v.ScientificallyVerified=false;
end
if strcmp(v.Scope,'archive')
    v.Why=['The experiment lives in the read-only archive. Playback and analysis of the recorded data ' ...
        'are supported; new computation from it is never allowed.'];
elseif v.ScientificallyVerified
    if ~strcmp(v.Compatibility,'verified-equivalent code state')
        v.Compatibility='scientific-verified';
        v.Why='Scientific fingerprint matches the current numerical chain; further computation is verified.';
    end
elseif strcmp(v.FingerprintKind,'legacy')
    v.Why=['Recorded data are intact and can be played back and analysed. This experiment was ' ...
        'created before provenance separation, so any new computation branching from it would be ' ...
        'scientifically unverified. Load the source flight as a fresh experiment to compute a new alternative.'];
else
    v.Why=['Recorded data are intact and can be played back and analysed. The experiment was created ' ...
        'under a different numerical code state; new computation from it would be scientifically unverified.'];
end
end

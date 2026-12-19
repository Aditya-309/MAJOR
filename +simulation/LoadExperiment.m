function b=LoadExperiment(id)
%LOADEXPERIMENT Verify detached manifest, identity, artifacts and ancestry.
id=char(id); seen={};
while true
    assert(~isempty(regexp(id,'^B12_[a-f0-9-]{36}$','once')) && ~ismember(id,seen), ...
        'Simulation:Load:ID','Invalid or cyclic branch ID.');
    try
        w=simulation.Registry('where',id);
    catch ex
        if strcmp(ex.identifier,'Simulation:Registry:Unknown')
            error('Simulation:Load:Incomplete','Branch is missing, incomplete or failed.');
        end
        rethrow(ex);
    end
    p=fullfile(w.Path,'Manifest.json');
    assert(isfile(p) && ~isfile(fullfile(w.Path,'Failed.json')), ...
        'Simulation:Load:Incomplete','Branch is missing, incomplete or failed.');
    m=jsondecode(fileread(p)); f=fullfile(w.Path,'Result.mat');
    assert(isfield(m,'Result') && strcmp(m.Result,'Result.mat') && ...
        strcmp(m.ID,id) && strcmp(m.Status,'Completed') && strcmp(m.Version,'12.1') && ...
        strcmp(m.SHA256,simulation.Digest('Result',{f})),'Simulation:Load:Integrity','Artifact or manifest mismatch.');
    if isfield(m,'ResultFileSHA256') && ~isempty(m.ResultFileSHA256)
        assert(strcmpi(m.ResultFileSHA256,simulation.FileSHA256(f)), ...
            'Simulation:Load:Integrity','Result file raw SHA-256 mismatch.');
    end
    if isempty(seen)
        z=load(f,'b'); b=z.b; root=b.Root;
        assert(strcmp(b.ID,id) && strcmp(b.Parent,m.Parent) && strcmp(b.Key,m.Key),'Simulation:Load:Identity','Branch identity mismatch.');
        if isfield(m,'FingerprintKind') && ~isempty(m.FingerprintKind)
            b.FingerprintKind=m.FingerprintKind;
        else
            b.FingerprintKind='legacy';
        end
    end
    assert(strcmp(root,m.Root),'Simulation:Load:Root','Invalid root reference.');
    if isempty(m.Parent),assert(strcmp(root,id),'Simulation:Load:Parent','Broken ancestry.');break;end
    seen{end+1}=id;id=m.Parent;
end
end

function p = SafePath(area,varargin)
%SAFEPATH Fixed roots, component allowlist and reparse-point checks.
r = fileparts(fileparts(mfilename('fullpath')));
switch area
    case 'store'
        base = getenv('MAJOR_SIM_STORE');
        if isempty(base)
            base = fullfile(r,'production','Simulation');
        else
            approved = char(java.io.File(fullfile(getenv('LOCALAPPDATA'),'B12_e8b8d04177')).getCanonicalPath());
            probe = char(java.io.File(base).getCanonicalPath());
            assert(strcmpi(probe,approved) || startsWith(lower(probe),lower([approved filesep])), ...
                'Simulation:Path:Override',['Simulation store overrides must live under the approved ' ...
                'B12_e8b8d04177 test area.']);
            base = probe;
        end
        base = char(java.io.File(base).getCanonicalPath());
    case 'archive', base = fullfile(fileparts(r),'MAJOR_ARCHIVE','Simulation');
    % Project-relative scratch: production operation must never depend on the
    % external B12 development workspace (self-containment requirement).
    case 'work', base = fullfile(r,'temp','Block12Work');
    case 'imports', base = fullfile(r,'imports');
    case 'model', base = fullfile(getenv('LOCALAPPDATA'),'JSBSim');
    case 'read', base = fullfile(r,'production');
    otherwise, error('Simulation:Path:Area','Unknown storage area.');
end
p = base;
for k = 1:numel(varargin)
    x = char(varargin{k});
    assert(isrow(x) && ~isempty(regexp(x,'^[A-Za-z0-9_+][A-Za-z0-9_.-]*$','once')) && x(end)~='.', ...
        'Simulation:Path:Unsafe','Invalid path component.');
    p = fullfile(p,x);
end
j = java.io.File(p);
assert(j.isAbsolute() && strcmpi(p,char(j.getCanonicalPath())), ...
    'Simulation:Path:Unsafe','Cannot verify path.');
while ~isempty(j)
    if j.exists()
        attr = System.IO.File.GetAttributes(char(j.getPath()));
        assert(~attr.HasFlag(System.IO.FileAttributes.ReparsePoint) || ...
            (contains(char(j.getPath()),'OneDrive') && strcmpi(char(j.toPath().toRealPath(javaArray('java.nio.file.LinkOption',0)).toString()),char(j.getPath()))), ...
            'Simulation:Path:Link','Unsafe reparse point.');
    else
        assert(~java.nio.file.Files.isSymbolicLink(j.toPath()),'Simulation:Path:Link','Dangling link.');
    end
    j = j.getParentFile();
end
end

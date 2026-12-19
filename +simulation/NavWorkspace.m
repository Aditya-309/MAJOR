function work = NavWorkspace(work)
%NAVWORKSPACE Guard an existing empty branch workspace, never the repo.
% Accept only the project-relative Block 12 scratch tree.
root = fileparts(fileparts(mfilename('fullpath')));
assert(ischar(work) && isrow(work) && isfolder(work), ...
    'Simulation:Navigate:Workspace','An existing local workspace is required.');
j = java.io.File(work);
work = char(j.getPath());
prefix = [char(java.io.File(fullfile(root,'temp','Block12Work')).getCanonicalPath()) filesep];
assert(j.isAbsolute() && strcmpi(work,char(j.getCanonicalPath())) && ...
    startsWith(work,prefix,'IgnoreCase',true), ...
    'Simulation:Navigate:Workspace','Not a canonical project scratch workspace.');
relative = strrep(work(numel(prefix)+1:end),filesep,'/');
assert(~isempty(regexp(relative, ...
    '^[A-Za-z0-9_+][A-Za-z0-9_.-]*$','once')), ...
    'Simulation:Navigate:Workspace','Workspace outside Block 12.');
while ~isempty(j)
    if j.exists()
        attr = System.IO.File.GetAttributes(char(j.getPath()));
        assert(~attr.HasFlag(System.IO.FileAttributes.ReparsePoint) || ...
            (contains(char(j.getPath()),'OneDrive') && strcmpi(char(j.toPath().toRealPath(javaArray('java.nio.file.LinkOption',0)).toString()),char(j.getPath()))), ...
            'Simulation:Navigate:Workspace','Linked workspaces are forbidden.');
    else
        assert(~java.nio.file.Files.isSymbolicLink(j.toPath()), ...
            'Simulation:Navigate:Workspace','Linked workspaces are forbidden.');
    end
    j = j.getParentFile();
end
assert(System.IO.Directory.GetFileSystemEntries(work).Length == 0, ...
    'Simulation:Navigate:Workspace','Workspace must be empty.');
end

function Manifest = LoadExperiment(ExperimentDirOrID, OutputRoot)
%LOADEXPERIMENT Read-only reload of a saved Block 11 experiment.
%
%   Manifest = LOADEXPERIMENT(ExperimentDir) loads the experiment
%   manifest from the given experiment directory.
%   Manifest = LOADEXPERIMENT(ExperimentID, OutputRoot) resolves the ID
%   under OutputRoot (default production/Resilience).
%
%   Strictly read-only: nothing is modified. The manifest schema version
%   is checked; unknown future versions are refused rather than
%   misread. NOTE: JSON round-trips turn empty arrays into doubles and
%   1-element struct arrays into scalar structs - consumers must guard
%   with isstruct/isfield (documented schema quirk).
%
%   See also: SaveExperiment, RunExperiment, GetResilienceExport.

    if ~(ischar(ExperimentDirOrID) || (isstring(ExperimentDirOrID) ...
            && isscalar(ExperimentDirOrID)))

        error( ...
            'Resilience:LoadExperiment:InvalidInput', ...
            'Input must be a text scalar.');

    end

    Target = char(ExperimentDirOrID);

    if nargin < 2 || isempty(OutputRoot)

        OutputRoot = defaultOutputRoot();

    end

    if isfolder(Target)

        ExperimentDir = Target;

    else

        ExperimentDir = fullfile(char(OutputRoot), Target);

    end

    ManifestFile = fullfile(ExperimentDir, 'ExperimentManifest.json');

    if ~isfile(ManifestFile)

        error( ...
            'Resilience:LoadExperiment:NotFound', ...
            'No experiment manifest at "%s".', ManifestFile);

    end

    Manifest = jsondecode(fileread(ManifestFile));

    if ~isstruct(Manifest) || ~isfield(Manifest, 'SchemaVersion')

        error( ...
            'Resilience:LoadExperiment:MalformedManifest', ...
            'Manifest "%s" has no SchemaVersion.', ManifestFile);

    end

    if ~strcmp(char(Manifest.SchemaVersion), '1.0')

        error( ...
            'Resilience:LoadExperiment:UnsupportedSchema', ...
            'Manifest schema "%s" is not supported by this reader.', ...
            char(Manifest.SchemaVersion));

    end

    Manifest.LoadedFrom = ManifestFile;

end

function Root = defaultOutputRoot()
%DEFAULTOUTPUTROOT production/Resilience of the project root.

    ThisFile = mfilename('fullpath');
    PackageDir = fileparts(ThisFile);
    ProjectRoot = fileparts(PackageDir);
    Root = fullfile(ProjectRoot, 'production', 'Resilience');

end

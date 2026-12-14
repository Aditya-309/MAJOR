function ManifestFile = SaveExperiment(ExperimentDir, Manifest)
%SAVEEXPERIMENT Atomically persist one Block 11 experiment manifest.
%
%   ManifestFile = SAVEEXPERIMENT(ExperimentDir, Manifest) writes
%   ExperimentManifest.json inside ExperimentDir using an ATOMIC
%   publish: the content is written to a temporary name, decoded and
%   verified in place, then renamed to the final name (the rename is the
%   commit point). A failed write can never leave a retrievable but
%   incomplete manifest.
%
%   Every executed experiment is saved automatically - including failed
%   attempts (Manifest.Status 'FAILED'/'PARTIAL' with error messages).
%   Existing manifests of OTHER experiments are never touched; re-saving
%   the SAME experiment updates its own manifest (single writer: the
%   experiment controller).
%
%   This function never writes to production/RunRegistry.json or any
%   protected artifact.
%
%   See also: LoadExperiment, RunExperiment.

    if ~(ischar(ExperimentDir) || (isstring(ExperimentDir) ...
            && isscalar(ExperimentDir)))

        error( ...
            'Resilience:SaveExperiment:InvalidPath', ...
            'ExperimentDir must be a text scalar.');

    end

    ExperimentDir = char(ExperimentDir);

    if ~isstruct(Manifest)

        error( ...
            'Resilience:SaveExperiment:InvalidManifest', ...
            'Manifest must be a structure.');

    end

    if ~isfolder(ExperimentDir)

        [Ok, Msg] = mkdir(ExperimentDir);

        if ~Ok

            error( ...
                'Resilience:SaveExperiment:DirectoryCreationFailed', ...
                'Cannot create "%s": %s', ExperimentDir, Msg);

        end

    end

    ManifestFile = fullfile(ExperimentDir, 'ExperimentManifest.json');
    TempFile = fullfile(ExperimentDir, ...
        ['ExperimentManifest_tmp_' char(datetime('now', ...
        'Format', 'yyyyMMdd_HHmmss_SSS')) '.json']);

    Text = jsonencode(Manifest, 'PrettyPrint', true);

    FID = fopen(TempFile, 'w');

    if FID < 0

        error( ...
            'Resilience:SaveExperiment:WriteFailed', ...
            'Cannot open temporary manifest "%s".', TempFile);

    end

    Count = fprintf(FID, '%s\n', Text);
    fclose(FID);

    if Count < numel(Text)

        error( ...
            'Resilience:SaveExperiment:WriteFailed', ...
            'Short write to "%s".', TempFile);

    end

    % Verify the temp file decodes to the intended schema version before
    % the rename commits it.
    Decoded = jsondecode(fileread(TempFile));

    if ~isstruct(Decoded) || ~isfield(Decoded, 'SchemaVersion')

        delete(TempFile);

        error( ...
            'Resilience:SaveExperiment:VerificationFailed', ...
            'Temporary manifest failed decode verification.');

    end

    if isfile(ManifestFile)

        % Replace only the manifest of THIS experiment (single writer).
        Backup = [ManifestFile '.prev'];

        if isfile(Backup)

            delete(Backup);

        end

        movefile(ManifestFile, Backup);

    end

    movefile(TempFile, ManifestFile);

end

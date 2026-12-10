function InitFile = BuildJSBSimInitialization( ...
    RunConfig, ...
    Scenario)
%BUILDJSBSIMINITIALIZATION Build the JSBSim initialization XML file.
%
%   InitFile = BuildJSBSimInitialization(RunConfig, Scenario)
%
%   Generates the Block 7 JSBSim initialization artifact using the frozen
%   Block 6 initial-condition interface.
%
%   Frozen Block 6 inputs used:
%       Scenario.InitialCondition.Speed_mps
%       Scenario.InitialCondition.Altitude_m
%
%   JSBSim uses native imperial units in the generated initialization file.
%   SI-to-imperial conversion is performed explicitly here.

    %% Input Validation

    if nargin ~= 2
        error( ...
            'Block7:BuildJSBSimInitialization:InvalidInputCount', ...
            ['BuildJSBSimInitialization requires exactly two inputs: ' ...
             'RunConfig and Scenario.']);
    end

    if ~isstruct(RunConfig) || ~isscalar(RunConfig)
        error( ...
            'Block7:BuildJSBSimInitialization:InvalidRunConfig', ...
            'RunConfig must be a scalar structure.');
    end

    if ~isstruct(Scenario) || ~isscalar(Scenario)
        error( ...
            'Block7:BuildJSBSimInitialization:InvalidScenario', ...
            'Scenario must be a scalar structure.');
    end

    if ~isfield(RunConfig, 'InitFile') || ...
            isempty(RunConfig.InitFile)

        error( ...
            'Block7:BuildJSBSimInitialization:MissingInitFile', ...
            'RunConfig.InitFile is required.');
    end

    if ~isfield(Scenario, 'InitialCondition') || ...
            ~isstruct(Scenario.InitialCondition) || ...
            ~isscalar(Scenario.InitialCondition)

        error( ...
            'Block7:BuildJSBSimInitialization:MissingInitialCondition', ...
            'Scenario.InitialCondition must be a scalar structure.');
    end

    InitialCondition = Scenario.InitialCondition;

    RequiredInitialFields = { ...
        'Latitude_rad', ...
        'Longitude_rad', ...
        'Altitude_m', ...
        'Roll_rad', ...
        'Pitch_rad', ...
        'Heading_rad', ...
        'Speed_mps'};

    for FieldIndex = 1:numel(RequiredInitialFields)

        FieldName = RequiredInitialFields{FieldIndex};

        if ~isfield(InitialCondition, FieldName) || ...
                ~isscalar(InitialCondition.(FieldName)) || ...
                ~isnumeric(InitialCondition.(FieldName)) || ...
                ~isreal(InitialCondition.(FieldName)) || ...
                ~isfinite(InitialCondition.(FieldName))

            error( ...
                'Block7:BuildJSBSimInitialization:InvalidInitialCondition', ...
                ['Scenario.InitialCondition.%s must be a finite real ' ...
                 'scalar.'], ...
                FieldName);
        end

    end

    if InitialCondition.Altitude_m < 0
        error( ...
            'Block7:BuildJSBSimInitialization:InvalidAltitude', ...
            'Scenario.InitialCondition.Altitude_m must be nonnegative.');
    end

    if InitialCondition.Speed_mps <= 0
        error( ...
            'Block7:BuildJSBSimInitialization:InvalidSpeed', ...
            'Scenario.InitialCondition.Speed_mps must be positive.');
    end

    %% Resolve Output Path

    InitFile = char(RunConfig.InitFile);

    [InitDirectory, ~, ~] = fileparts(InitFile);

    if isempty(InitDirectory)
        error( ...
            'Block7:BuildJSBSimInitialization:InvalidInitPath', ...
            'RunConfig.InitFile must include a valid directory path.');
    end

    if ~isfolder(InitDirectory)
        mkdir(InitDirectory);
    end

    %% Unit Conversion
    %
    % JSBSim initialization elements use degrees for angles, feet for
    % altitude and ft/s for speed (verified against the installed c172p
    % reset00.xml). The previous property-style initialization
    % (<property value="...">ic/...</property>) is silently ignored by
    % JSBSim and must not be reintroduced.
    MetreToFoot = 3.280839895013123;
    RadianToDegree = 180 / pi;

    Latitude_deg = ...
        InitialCondition.Latitude_rad * RadianToDegree;
    Longitude_deg = ...
        InitialCondition.Longitude_rad * RadianToDegree;
    Roll_deg = ...
        InitialCondition.Roll_rad * RadianToDegree;
    Pitch_deg = ...
        InitialCondition.Pitch_rad * RadianToDegree;
    Heading_deg = ...
        InitialCondition.Heading_rad * RadianToDegree;
    Altitude_ft = ...
        InitialCondition.Altitude_m * MetreToFoot;
    Speed_fps = ...
        InitialCondition.Speed_mps * MetreToFoot;

    %% Build JSBSim Initialization XML
    %
    % Element-style initialization. All seven Block 6 initial conditions
    % are propagated (A2): position, attitude, heading and speed.

    XMLLines = {
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<initialize name="Block7InitialCondition">'
        '  <description>'
        '    Block 7 generated initialization condition.'
        '  </description>'
        ''
        sprintf('  <latitude unit="DEG">  %.15g </latitude>', ...
            Latitude_deg)
        sprintf('  <longitude unit="DEG"> %.15g </longitude>', ...
            Longitude_deg)
        sprintf('  <phi unit="DEG">       %.15g </phi>', ...
            Roll_deg)
        sprintf('  <theta unit="DEG">     %.15g </theta>', ...
            Pitch_deg)
        sprintf('  <psi unit="DEG">       %.15g </psi>', ...
            Heading_deg)
        sprintf('  <altitude unit="FT">   %.15g </altitude>', ...
            Altitude_ft)
        sprintf('  <vt unit="FT/SEC">     %.15g </vt>', ...
            Speed_fps)
        '  <gamma unit="DEG">     0 </gamma>'
        ''
        '</initialize>'
        };

    %% Write File

    FileID = fopen( ...
        InitFile, ...
        'w');

    if FileID == -1
        error( ...
            'Block7:BuildJSBSimInitialization:FileOpenFailed', ...
            'Unable to open initialization file for writing: %s', ...
            InitFile);
    end

    CleanupObject = onCleanup(@() fclose(FileID));

    for LineIndex = 1:numel(XMLLines)

        fprintf( ...
            FileID, ...
            '%s\n', ...
            XMLLines{LineIndex});

    end

    clear CleanupObject;

    %% Final Verification

    if ~isfile(InitFile)
        error( ...
            'Block7:BuildJSBSimInitialization:FileCreationFailed', ...
            'Initialization file was not created successfully.');
    end

end
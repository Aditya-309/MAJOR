function ScriptFile = BuildJSBSimScript( ...
    RunConfig, ...
    Scenario, ...
    Timeline)
%BUILDJSBSIMSCRIPT Build the JSBSim execution script for Block 7.
%
%   ScriptFile = BuildJSBSimScript(RunConfig, Scenario, Timeline)
%
%   Generates the JSBSim run script for one scenario. The script
%   propagates the complete scenario timeline into the executed JSBSim
%   run (correction A3):
%
%       - engine start (throttle, mixture, magneto, starter)
%       - one initial full trim establishing the trimmed reference state
%       - time-boxed control-surface/throttle command pulses derived
%         from the scenario phase windows
%         (flightscenario.BuildControlSchedule)
%       - the failure trigger of scenario 7 (jammed nose-down elevator,
%         throttle cut, engine cut)
%       - the NED wind profile of the scenario converted to the JSBSim
%         native wind properties (atmosphere/wind-*-fps)
%
%   The script's initialize= reference always points at the run-specific
%   Init.xml in RunConfig.InitFile (correction A4).
%
%   JSBSim syntax used here is verified against the installed c172
%   scripts and against executed probe runs:
%       <set name=... action="FG_RAMP" value=... tc=.../>
%       <set name=... type="FG_DELTA" value=... action="FG_RAMP" tc=.../>
%       <set name=...><function><table>
%           <independentVar> simulation/sim-time-sec </independentVar>
%           <tableData>...one time/value pair per line...</tableData>
%       </table></function></set>

    %% Input Validation

    if nargin ~= 3
        error( ...
            'Block7:BuildJSBSimScript:InvalidInputCount', ...
            ['BuildJSBSimScript requires exactly three inputs: ' ...
             'RunConfig, Scenario, and Timeline.']);
    end

    if ~isstruct(RunConfig) || ~isscalar(RunConfig)
        error( ...
            'Block7:BuildJSBSimScript:InvalidRunConfig', ...
            'RunConfig must be a scalar structure.');
    end

    if ~isstruct(Scenario) || ~isscalar(Scenario)
        error( ...
            'Block7:BuildJSBSimScript:InvalidScenario', ...
            'Scenario must be a scalar structure.');
    end

    if ~isstruct(Timeline) || ~isscalar(Timeline)
        error( ...
            'Block7:BuildJSBSimScript:InvalidTimeline', ...
            'Timeline must be a scalar structure.');
    end

    if ~isfield(RunConfig, 'ScriptFile') || ...
            isempty(RunConfig.ScriptFile)

        error( ...
            'Block7:BuildJSBSimScript:MissingScriptFile', ...
            'RunConfig.ScriptFile is required.');
    end

    if ~isfield(RunConfig, 'InitFile') || ...
            isempty(RunConfig.InitFile)

        error( ...
            'Block7:BuildJSBSimScript:MissingInitFile', ...
            'RunConfig.InitFile is required.');
    end

    if ~isfield(RunConfig, 'Duration_s') || ...
            ~isscalar(RunConfig.Duration_s) || ...
            ~isnumeric(RunConfig.Duration_s) || ...
            ~isfinite(RunConfig.Duration_s) || ...
            RunConfig.Duration_s < 0

        error( ...
            'Block7:BuildJSBSimScript:InvalidDuration', ...
            'RunConfig.Duration_s must be a finite non-negative scalar.');
    end

    if ~isfield(RunConfig, 'Aircraft') || ...
            isempty(RunConfig.Aircraft)

        error( ...
            'Block7:BuildJSBSimScript:MissingAircraft', ...
            'RunConfig.Aircraft is required.');
    end

    if ~isfield(Timeline, 'Time_s') || ...
            isempty(Timeline.Time_s)

        error( ...
            'Block7:BuildJSBSimScript:MissingTimelineTime', ...
            'Timeline.Time_s is required.');
    end

    if ~isfield(Timeline, 'SampleTime_s') || ...
            isempty(Timeline.SampleTime_s)

        error( ...
            'Block7:BuildJSBSimScript:MissingSampleTime', ...
            'Timeline.SampleTime_s is required.');
    end

    Time_s = Timeline.Time_s(:);

    if ~isnumeric(Time_s) || ...
            any(~isfinite(Time_s)) || ...
            any(diff(Time_s) <= 0)

        error( ...
            'Block7:BuildJSBSimScript:InvalidTimelineTime', ...
            'Timeline.Time_s must be finite and strictly increasing.');
    end

    SampleTime_s = Timeline.SampleTime_s;

    if ~isscalar(SampleTime_s) || ...
            ~isnumeric(SampleTime_s) || ...
            ~isfinite(SampleTime_s) || ...
            SampleTime_s <= 0

        error( ...
            'Block7:BuildJSBSimScript:InvalidSampleTime', ...
            'Timeline.SampleTime_s must be a positive finite scalar.');
    end

    %% Resolve Paths

    ScriptFile = char(RunConfig.ScriptFile);

    [ScriptDirectory, ~, ~] = fileparts(ScriptFile);

    if isempty(ScriptDirectory)
        error( ...
            'Block7:BuildJSBSimScript:InvalidScriptPath', ...
            'RunConfig.ScriptFile must include a directory path.');
    end

    if ~isfolder(ScriptDirectory)
        mkdir(ScriptDirectory);
    end

    InitFile = char(RunConfig.InitFile);

    InitReference = strrep( ...
        InitFile, ...
        '\', ...
        '/');

    %% Build Control Schedule (Block 6 intent -> JSBSim commands)

    Schedule = ...
        flightscenario.BuildControlSchedule(Scenario, Timeline);

    %% Build Script XML

    AircraftName = char(string(RunConfig.Aircraft));

    EndTime_s = RunConfig.Duration_s;

    XMLLines = {
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<runscript name="Block7GroundTruthRun">'
        '  <description>'
        '    Block 7 generated JSBSim ground-truth execution script.'
        '  </description>'
        ''
        sprintf('  <use aircraft="%s" initialize="%s">', ...
            AircraftName, ...
            InitReference)
        '  </use>'
        ''
        sprintf( ...
            '  <run start="0.0" end="%.15g" dt="%.15g">', ...
            EndTime_s, ...
            SampleTime_s)
        };

    %% Engine start (verified against installed c172 script patterns)

    XMLLines = [XMLLines; {
        ''
        '    <!-- Engine start -->'
        '    <event name="EngineStart">'
        '      <condition> simulation/sim-time-sec ge 0.01 </condition>'
        '      <set name="fcs/throttle-cmd-norm" action="FG_RAMP" value="0.65" tc="0.05"/>'
        '      <set name="fcs/mixture-cmd-norm" action="FG_RAMP" value="1.0" tc="0.05"/>'
        '      <set name="propulsion/magneto_cmd" value="3"/>'
        '      <set name="propulsion/starter_cmd" value="1"/>'
        '    </event>'
        ''
        '    <!-- Initial full trim: establishes the trimmed reference state -->'
        '    <event name="InitialTrim">'
        sprintf( ...
            '      <condition> simulation/sim-time-sec gt %.15g </condition>', ...
            Schedule.TrimTime_s)
        '      <set name="simulation/do_simple_trim" value="1"/>'
        '    </event>'
        }];

    %% Control command steps (one-shot FG_DELTA ramps)
    %
    % Each step applies its channel deltas once at Time_s and holds them.
    % A later step undoes a delta to return a channel toward trim. This
    % reproduces the empirically calibrated piecewise command (a single
    % FG_RAMP delta per step) without Apply/Remove overshoot.

    if isfield(Schedule, 'Steps')
        CommandSteps = Schedule.Steps;
    else
        CommandSteps = Schedule.Pulses;
    end

    for StepIndex = 1:numel(CommandSteps)

        Step = CommandSteps(StepIndex);

        StepSets = {};

        ChannelMap = { ...
            'fcs/elevator-cmd-norm', Step.ElevatorDelta_norm; ...
            'fcs/aileron-cmd-norm',  Step.AileronDelta_norm; ...
            'fcs/rudder-cmd-norm',   Step.RudderDelta_norm; ...
            'fcs/throttle-cmd-norm', Step.ThrottleDelta_norm};

        for ChannelIndex = 1:size(ChannelMap, 1)

            Delta = ChannelMap{ChannelIndex, 2};

            if Delta == 0
                continue
            end

            StepSets{end + 1, 1} = sprintf( ...
                ['        <set name="%s" type="FG_DELTA" ' ...
                 'value="%.15g" action="FG_RAMP" tc="%.15g"/>'], ...
                ChannelMap{ChannelIndex, 1}, ...
                Delta, ...
                Schedule.RampTimeConstant_s);

        end

        if isempty(StepSets)
            continue
        end

        XMLLines = [XMLLines; {
            ''
            sprintf('    <!-- Step: %s -->', Step.Name)
            sprintf('    <event name="%s" continuous="true">', ...
                Step.Name)
            sprintf( ...
                '      <condition> simulation/sim-time-sec ge %.15g </condition>', ...
                Step.Time_s)
            }]; %#ok<AGROW>

        % StepSets is a cell column and must be spliced as rows.
        XMLLines = [XMLLines; StepSets]; %#ok<AGROW>

        XMLLines = [XMLLines; {
            '    </event>'
            }]; %#ok<AGROW>

    end

    %% Failure trigger (scenario 7)

    if Schedule.Failure.Enabled

        Failure = Schedule.Failure;

        XMLLines = [XMLLines; {
            ''
            sprintf('    <!-- FAILURE TRIGGER (%s) at %.15g s -->', ...
                Failure.Type, Failure.TriggerTime_s)
            '    <event name="FailureElevatorJam" continuous="true">'
            sprintf( ...
                '      <condition> simulation/sim-time-sec ge %.15g </condition>', ...
                Failure.TriggerTime_s)
            sprintf( ...
                ['        <set name="fcs/elevator-cmd-norm" ' ...
                 'action="FG_RAMP" value="%.15g" tc="1.0"/>'], ...
                Failure.ElevatorCommand_norm)
            sprintf( ...
                ['        <set name="fcs/throttle-cmd-norm" ' ...
                 'action="FG_RAMP" value="%.15g" tc="1.0"/>'], ...
                Failure.ThrottleCommand_norm)
            '    </event>'
            }];

        if Failure.CutMagneto

            XMLLines = [XMLLines; {
                '    <event name="FailureEngineCut" continuous="true">'
                sprintf( ...
                    '      <condition> simulation/sim-time-sec ge %.15g </condition>', ...
                    Failure.TriggerTime_s)
                '      <set name="propulsion/magneto_cmd" value="0"/>'
                '    </event>'
                }];

        end

    end

    %% Wind schedule (NED m/s -> JSBSim atmosphere/wind-*-fps)

    if ~isempty(Schedule.Wind)

        Wind = Schedule.Wind;

        WindChannels = { ...
            'atmosphere/wind-north-fps', Wind.North_fps; ...
            'atmosphere/wind-east-fps',  Wind.East_fps; ...
            'atmosphere/wind-down-fps',  Wind.Down_fps};

        XMLLines = [XMLLines; {
            ''
            '    <!-- Scenario wind (Block 6 Timeline.Wind, m/s -> ft/s) -->'
            '    <event name="WindSchedule" continuous="true">'
            '      <condition> simulation/sim-time-sec ge 0 </condition>'
            }];

        for ChannelIndex = 1:size(WindChannels, 1)

            TableRows = cell(numel(Wind.Time_s), 1);

            for RowIndex = 1:numel(Wind.Time_s)
                TableRows{RowIndex, 1} = sprintf( ...
                    '          %.15g %.15g', ...
                    Wind.Time_s(RowIndex), ...
                    WindChannels{ChannelIndex, 2}(RowIndex));
            end

            XMLLines = [XMLLines; {
                sprintf('      <set name="%s">', ...
                    WindChannels{ChannelIndex, 1})
                '        <function>'
                '          <table>'
                ['            <independentVar> simulation/sim-time-sec ' ...
                 '</independentVar>']
                '            <tableData>'
                }]; %#ok<AGROW>

            % TableRows is a cell column: splice as rows.
            XMLLines = [XMLLines; TableRows]; %#ok<AGROW>

            XMLLines = [XMLLines; {
                '            </tableData>'
                '          </table>'
                '        </function>'
                '      </set>'
                }]; %#ok<AGROW>

        end

        XMLLines = [XMLLines; {
            '    </event>'
            }];

    end

    %% Close run element

    XMLLines = [XMLLines; {
        ''
        '  </run>'
        ''
        '</runscript>'
        }];

    %% Write Script

    FileID = fopen( ...
        ScriptFile, ...
        'w');

    if FileID == -1
        error( ...
            'Block7:BuildJSBSimScript:FileOpenFailed', ...
            'Unable to open script file for writing: %s', ...
            ScriptFile);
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

    if ~isfile(ScriptFile)
        error( ...
            'Block7:BuildJSBSimScript:FileCreationFailed', ...
            'JSBSim script file was not created successfully.');
    end

end

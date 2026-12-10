function [GroundTruth, Termination] = DetectTermination( ...
    GroundTruth, ...
    RawExtras, ...
    Scenario)
%DETECTTERMINATION Detect simulated failure impact and truncate truth.
%
%   [GroundTruth, Termination] = DetectTermination( ...
%       GroundTruth, RawExtras, Scenario)
%
%   Scenario 7 (SimulatedControlFailure) is a SIMULATED failure scenario,
%   not a validated real-world crash model. The requirement (A5) is to
%   produce a physically interpretable descent and impact condition and
%   to avoid fabricating telemetry after simulation termination.
%
%   Impact detection uses the raw above-ground-level column: the first
%   sample at or below the gear static height after the failure trigger
%   is the impact sample. The canonical ground truth is truncated at that
%   sample so no post-impact data enters downstream processing.
%
%   For scenarios without an enabled failure event the inputs are
%   returned unchanged with Termination.Occurred = false.
%
%   Termination fields:
%       Occurred              logical
%       Reason                char ('SimulatedGroundImpact',
%                             'NoImpactWithinRun' or 'NotApplicable')
%       FailureType           char
%       FailureTriggerTime_s  scalar
%       ImpactTime_s          scalar (NaN when no impact)
%       ImpactAltitude_m      scalar (NaN when no impact)
%       TruncatedSamples      count of raw samples removed

    %% Input Validation

    if nargin ~= 3
        error( ...
            'Block7:DetectTermination:InvalidInputCount', ...
            'DetectTermination requires three inputs.');
    end

    if ~isstruct(GroundTruth) || ~isscalar(GroundTruth)
        error( ...
            'Block7:DetectTermination:InvalidGroundTruth', ...
            'GroundTruth must be a scalar structure.');
    end

    if ~isstruct(Scenario) || ~isscalar(Scenario)
        error( ...
            'Block7:DetectTermination:InvalidScenario', ...
            'Scenario must be a scalar structure.');
    end

    %% Default: no termination

    Termination = struct( ...
        'Occurred', false, ...
        'Reason', 'NotApplicable', ...
        'FailureType', 'None', ...
        'FailureTriggerTime_s', NaN, ...
        'ImpactTime_s', NaN, ...
        'ImpactAltitude_m', NaN, ...
        'TruncatedSamples', 0);

    FailureEnabled = false;
    Failure = struct('Type', 'None', 'StartTime_s', NaN);

    if isfield(Scenario, 'Events') && ...
            isfield(Scenario.Events, 'Failure') && ...
            isfield(Scenario.Events.Failure, 'Enabled') && ...
            Scenario.Events.Failure.Enabled

        FailureEnabled = true;
        Failure = Scenario.Events.Failure;
    end

    if ~FailureEnabled
        return
    end

    if isempty(RawExtras) || ~isfield(RawExtras, 'AltitudeAGL_m')
        error( ...
            'Block7:DetectTermination:MissingAltitudeAGL', ...
            ['RawExtras.AltitudeAGL_m is required for failure ' ...
             'termination detection.']);
    end

    %% Impact detection
    %
    % The c172p model rests on its gear at approximately 4.4 ft (1.34 m)
    % above ground level. Impact is the first sample at or below 1.5 m
    % AGL after the failure trigger.

    GearStaticHeight_m = 1.34;
    ImpactThreshold_m = 1.5;

    Time_s = GroundTruth.Time_s(:);
    AltitudeAGL_m = RawExtras.AltitudeAGL_m(:);

    if numel(AltitudeAGL_m) ~= numel(Time_s)
        error( ...
            'Block7:DetectTermination:SizeMismatch', ...
            'RawExtras.AltitudeAGL_m must match GroundTruth.Time_s.');
    end

    TriggerTime_s = Failure.StartTime_s;

    CandidateIndices = find( ...
        Time_s >= TriggerTime_s & ...
        AltitudeAGL_m <= ImpactThreshold_m);

    if isempty(CandidateIndices)

        % Failure occurred but the run ended before ground contact.
        Termination.Occurred = true;
        Termination.Reason = 'NoImpactWithinRun';
        Termination.FailureType = char(Failure.Type);
        Termination.FailureTriggerTime_s = TriggerTime_s;
        return
    end

    ImpactIndex = CandidateIndices(1);
    ImpactTime_s = Time_s(ImpactIndex);

    %% Truncate the canonical ground truth at the impact sample
    %
    % No data after the impact sample is retained (A5: avoid fabricating
    % telemetry after simulation termination).

    TruncatedSamples = numel(Time_s) - ImpactIndex;

    GroundTruth.Time_s = GroundTruth.Time_s(1:ImpactIndex);
    GroundTruth.Position.Latitude_rad = ...
        GroundTruth.Position.Latitude_rad(1:ImpactIndex);
    GroundTruth.Position.Longitude_rad = ...
        GroundTruth.Position.Longitude_rad(1:ImpactIndex);
    GroundTruth.Position.Altitude_m = ...
        GroundTruth.Position.Altitude_m(1:ImpactIndex);
    GroundTruth.VelocityBody_mps = ...
        GroundTruth.VelocityBody_mps(1:ImpactIndex, :);
    GroundTruth.AngularRateBody_radps = ...
        GroundTruth.AngularRateBody_radps(1:ImpactIndex, :);
    GroundTruth.Euler_rad = ...
        GroundTruth.Euler_rad(1:ImpactIndex, :);
    GroundTruth.AirDensity_kgpm3 = ...
        GroundTruth.AirDensity_kgpm3(1:ImpactIndex);
    GroundTruth.SampleCount = ImpactIndex;

    Termination.Occurred = true;
    Termination.Reason = 'SimulatedGroundImpact';
    Termination.FailureType = char(Failure.Type);
    Termination.FailureTriggerTime_s = TriggerTime_s;
    Termination.ImpactTime_s = ImpactTime_s;
    Termination.ImpactAltitude_m = ...
        GroundTruth.Position.Altitude_m(end);
    Termination.TruncatedSamples = TruncatedSamples;

    % Gear static height recorded for validation reporting.
    Termination.GearStaticHeight_m = GearStaticHeight_m;

end

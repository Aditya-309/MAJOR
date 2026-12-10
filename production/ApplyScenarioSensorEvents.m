function [Telemetry, EventReport] = ApplyScenarioSensorEvents( ...
    Telemetry, Scenario)
%APPLYSCENARIOSENSOREVENTS Realize scenario sensor events in the streams.
%
%   [Telemetry, EventReport] = APPLYSCENARIOSENSOREVENTS(Telemetry,
%   Scenario) applies the scenario's declared SENSOR events to the
%   generated realistic telemetry so that an event named in the scenario
%   is genuinely present in the measurements - event metadata alone must
%   never be presented as a simulated event.
%
%   Currently realized:
%       Scenario.Events.GPSOutage (Enabled, StartTime_s, EndTime_s)
%           -> GNSS.Available = false for every GNSS sample inside the
%              window (measurement interruption; ground truth stays
%              uninterrupted by design). The preprocessing chain reads
%              Stream.Available and marks those rows SourceAvailable
%              false, so estimation runs degraded navigation over the
%              window and recovers afterwards.
%
%   EventReport fields: GPSOutage (struct with Applied, Window_s,
%   RowsAffected, RowsTotal) - recorded into the run's generation
%   provenance by the generation drivers.
%
%   Shared by both generation paths (ProductionRunLauncher and
%   GenerateProductionRun) so interactive and programmatic runs realize
%   identical event semantics. No frozen block is modified: this is the
%   documented stream-finalization step of the generation flow.

    if nargin ~= 2
        error( ...
            'Sweep:ApplyScenarioSensorEvents:InputCount', ...
            'Two inputs are required.');
    end

    if ~isstruct(Telemetry) || ~isfield(Telemetry, 'GNSS')
        error( ...
            'Sweep:ApplyScenarioSensorEvents:InvalidTelemetry', ...
            'Telemetry must be a struct with a GNSS stream.');
    end

    if ~isstruct(Scenario) || ~isfield(Scenario, 'Events')
        error( ...
            'Sweep:ApplyScenarioSensorEvents:InvalidScenario', ...
            'Scenario must be a struct with an Events field.');
    end

    EventReport = struct();
    EventReport.GPSOutage = struct('Applied', false, ...
        'Window_s', [NaN, NaN], 'RowsAffected', 0, ...
        'RowsTotal', numel(Telemetry.GNSS.Time_s));

    if ~isfield(Scenario.Events, 'GPSOutage') || ...
            ~isfield(Scenario.Events.GPSOutage, 'Enabled') || ...
            ~Scenario.Events.GPSOutage.Enabled
        return
    end

    Outage = Scenario.Events.GPSOutage;

    if ~(isfield(Outage, 'StartTime_s') && isfield(Outage, 'EndTime_s') ...
            && isfinite(Outage.StartTime_s) && isfinite(Outage.EndTime_s) ...
            && Outage.EndTime_s > Outage.StartTime_s)

        error( ...
            'Sweep:ApplyScenarioSensorEvents:InvalidOutageWindow', ...
            ['Scenario.Events.GPSOutage requires finite ', ...
             'StartTime_s < EndTime_s when Enabled.']);

    end

    Time_s = Telemetry.GNSS.Time_s(:);
    InWindow = Time_s >= Outage.StartTime_s & Time_s <= Outage.EndTime_s;

    if ~isfield(Telemetry.GNSS, 'Available')
        error( ...
            'Sweep:ApplyScenarioSensorEvents:MissingAvailable', ...
            'The GNSS stream has no Available field to interrupt.');
    end

    Telemetry.GNSS.Available(InWindow) = false;

    EventReport.GPSOutage = struct('Applied', true, ...
        'Window_s', [Outage.StartTime_s, Outage.EndTime_s], ...
        'RowsAffected', sum(InWindow), ...
        'RowsTotal', numel(Time_s));

end
function M = SensorHealthMonitor(Config)
%SENSORHEALTHMONITOR Truth-independent sensor fault monitoring.
%
%   M = SENSORHEALTHMONITOR(Config) creates the per-sensor-type health
%   state used by RunFilter for fault detection, isolation and recovery
%   (robustness cycle C). No fault labels or truth are ever consumed:
%   the monitor sees only the filter's own pre-gate normalized
%   innovation statistics (NIS).
%
%   Per measurement type (1 GNSS velocity, 2 GNSS position,
%   3 magnetometer, 4 air data) the monitor keeps:
%       .Ewma        - exponentially weighted mean of NIS/DoF
%       .Cusum       - one-sided CUSUM of the excess over the expected
%                      level: C <- max(0, C + NIS/DoF - k)
%       .Status      - 'HEALTHY' | 'DEGRADED' | 'UNAVAILABLE'
%       .Consecutive - counter for hysteresis/recovery
%       .Events      - detection log (time, status transition)
%
%   State machine (hysteresis + controlled recovery):
%       HEALTHY    -> DEGRADED     when Cusum > DegradedThreshold
%       DEGRADED   -> UNAVAILABLE  when Cusum > UnavailableThreshold
%       any        -> HEALTHY      when Cusum < RecoveryThreshold for
%                                  RecoveryCount consecutive updates
%
%   IMU propagation-input health: the IMU has no measurement stream of
%   its own; a corrupted propagation input manifests as persistent
%   innovation excess in the ATTITUDE reference (magnetometer) while
%   the position reference (GNSS position) stays consistent. The
%   monitor therefore exposes ImuStatus, inferred from the
%   mag-vs-GNSS-position status combination. This is an inference, not
%   an identification, and is documented as such.
%
%   The monitor is DIAGNOSTIC/ISOLATION only: it never modifies NIS
%   values, innovation statistics or covariances. Pre-gate statistics
%   are recorded unconditionally regardless of isolation decisions.
%
%   See also: MonitorUpdate, MonitorStatus.

    if nargin < 1 || isempty(Config)
        Config = estimation.EstimationConfig();
    end

    SH = Config.SensorHealth;

    M = struct();
    M.Enable = SH.Enable;
    M.IsolationEnable = SH.IsolationEnable;
    M.IsolateTypes = SH.IsolateTypes;
    M.k = SH.CusumReference;
    M.CusumCap = SH.CusumCap;
    M.DegradedThreshold = SH.DegradedThreshold;
    M.UnavailableThreshold = SH.UnavailableThreshold;
    M.RecoveryThreshold = SH.RecoveryThreshold;
    M.RecoveryCount = SH.RecoveryCount;
    M.DegradedCount = SH.DegradedCount;
    M.EwmaAlpha = SH.EwmaAlpha;

    for t = 1:5
        M.Type(t) = struct( ...
            'Ewma', 1, 'Cusum', 0, 'Status', 'HEALTHY', ...
            'Consecutive', 0, 'Updates', 0, ...
            'Detections', 0, 'Isolations', 0, ...
            'Events', {{}});
    end

    M.ImuStatus = 'HEALTHY';
    M.ImuBasis = 'inferred from magnetometer vs GNSS position status';

end

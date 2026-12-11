function [M, Status, Action] = MonitorUpdate(M, Type, NIS, t)
%MONITORUPDATE Update the sensor health monitor with one pre-gate NIS.
%
%   [M, Status, Action] = MONITORUPDATE(M, Type, NIS, t) updates the
%   per-type CUSUM/EWMA state with the pre-gate NIS of one measurement
%   and returns the resulting Status ('HEALTHY' | 'DEGRADED' |
%   'UNAVAILABLE') and the Action the caller should take:
%       'Apply'    - apply the measurement normally
%       'FlagOnly' - apply but mark the outcome as degraded
%       'Isolate'  - do not apply (pre-gate NIS is still recorded)
%
%   Truth-independent: only NIS and the measurement type are consumed.
%
%   INTERNAL function.

    if ~M.Enable
        Status = 'HEALTHY';
        Action = 'Apply';
        return
    end

    if ~(isnumeric(NIS) && isscalar(NIS) && isfinite(NIS) && NIS >= 0) ...
            || ~(isnumeric(Type) && isscalar(Type) && Type >= 1 && ...
            Type <= 5 && Type == round(Type)) || Type == 1
        % Invalid input (numerical NIS issue, unknown code, or the IMU
        % propagation code which has no measurement NIS): do not feed
        % the monitor; keep the last status.
        if isnumeric(Type) && isscalar(Type) && Type >= 1 && ...
                Type <= 5 && Type == round(Type)
            Status = M.Type(Type).Status;
        else
            Status = 'HEALTHY';
        end
        Action = localAction(M, Status, Type);
        return
    end

    R = M.Type(Type);
    R.Updates = R.Updates + 1;

    NormNIS = NIS / 3;              % per-DoF expectation is 1 (3-DoF)
    R.Ewma = (1 - M.EwmaAlpha) * R.Ewma + M.EwmaAlpha * NormNIS;
    R.Cusum = max(0, R.Cusum + NormNIS - M.k);
    % Cap the accumulator (standard CUSUM practice): without a cap the
    % recovery time equals the fault duration, which defeats controlled
    % recovery. The cap bounds the recovery delay to ~CusumCap/0.5
    % updates after the fault clears.
    R.Cusum = min(R.Cusum, M.CusumCap);

    Prev = R.Status;

    switch Prev
        case 'HEALTHY'
            if R.Cusum > M.UnavailableThreshold
                R.Status = 'UNAVAILABLE';
            elseif R.Cusum > M.DegradedThreshold
                R.Status = 'DEGRADED';
            end

        case 'DEGRADED'
            if R.Cusum > M.UnavailableThreshold
                R.Status = 'UNAVAILABLE';
            elseif R.Cusum < M.RecoveryThreshold
                R.Consecutive = R.Consecutive + 1;
                if R.Consecutive >= M.RecoveryCount
                    R.Status = 'HEALTHY';
                    R.Consecutive = 0;
                end
            else
                R.Consecutive = 0;
            end

        case 'UNAVAILABLE'
            if R.Cusum < M.RecoveryThreshold
                R.Consecutive = R.Consecutive + 1;
                if R.Consecutive >= M.RecoveryCount
                    R.Status = 'HEALTHY';
                    R.Consecutive = 0;
                end
            else
                R.Consecutive = 0;
            end
    end

    if ~strcmp(Prev, R.Status)
        R.Detections = R.Detections + 1;
        R.Events{end + 1} = sprintf('t=%.3f type=%d %s->%s (Cusum %.2f)', ...
            t, Type, Prev, R.Status, R.Cusum);
    end

    if strcmp(R.Status, 'UNAVAILABLE')
        R.Isolations = R.Isolations + 1;
    end

    M.Type(Type) = R;

    % IMU propagation-input health (inference, documented):
    % a persistent attitude-reference excess with a consistent position
    % reference points at the propagation input, not at the sensors.
    % (Codes: 2 = GNSS position, 4 = magnetometer.)
    Mag = M.Type(4).Status;
    Pos = M.Type(2).Status;

    if strcmp(Mag, 'HEALTHY')
        M.ImuStatus = 'HEALTHY';
    elseif strcmp(Pos, 'HEALTHY')
        M.ImuStatus = 'DEGRADED';
    else
        M.ImuStatus = 'UNAVAILABLE';
    end

    Status = R.Status;
    Action = localAction(M, Status, Type);

end

function Action = localAction(M, Status, Type)
    % Isolation is restricted to the GNSS streams (types 2 and 3): a
    % persistent GNSS excess is unambiguous and isolating it is safe
    % (the other references keep the solution). The magnetometer is the
    % SOLE attitude reference: elevated mag NIS can reflect the known
    % model-gap (RC1) rather than a sensor fault, and isolating it
    % converts a model inconsistency into unobservability (measured:
    % S5 diverges when the mag is isolated). The mag is therefore
    % monitor-FLAGGED (status/events) but never isolated.
    if strcmp(Status, 'UNAVAILABLE') && M.IsolationEnable && ...
            any(Type == M.IsolateTypes)
        Action = 'Isolate';
    elseif strcmp(Status, 'DEGRADED')
        Action = 'FlagOnly';
    else
        Action = 'Apply';
    end
end

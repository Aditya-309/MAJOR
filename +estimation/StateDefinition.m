function Definition = StateDefinition(EnableGNSSBiasStates, EnableGNSSVelocityBiasStates)
%   Definition = STATEDEFINITION(EnableGNSSBiasStates,
%   EnableGNSSVelocityBiasStates) - optional logical flags (default
%   FALSE, FALSE = the approved 15-state model).
%       EnableGNSSBiasStates = true -> +3 Gauss-Markov GNSS
%           position-bias states (realism change A1, authorized
%           2026-11-21): the model then matches the correlated GNSS
%           error that Block 5 injects.
%       EnableGNSSVelocityBiasStates = true -> +3 constant GNSS
%           velocity-bias states (RC2 correction, 2026-12-10): a
%           persistent GNSS velocity measurement offset is modeled
%           instead of being absorbed into the aircraft velocity state.
%           REQUIRES EnableGNSSBiasStates = true (keeps the dimension
%           map 15 / 18 / 21 unambiguous).
%STATEDEFINITION Canonical Block 10 state-vector definition.
%
%   Definition = STATEDEFINITION() returns the approved 15-state ZYX
%   Euler state definition used by the Block 10 estimators.
%
%   State vector (column):
%   15-state:  x = [pN; pE; pD; vN; vE; vD; roll; pitch; yaw; ...
%                   bax; bay; baz; bgx; bgy; bgz]
%   18-state:  ... + [bgn; bge; bgd]
%   21-state:  ... + [bgn; bge; bgd; bvn; bve; bvd]
%
%   Indices and units:
%       1-3   NED position (m), local NED frame anchored at the run
%             navigation origin (see InitializeState)
%       4-6   NED velocity (m/s)
%       7-9   Roll, pitch, yaw (rad), ZYX (yaw-pitch-roll) order
%       10-12 Accelerometer bias (m/s^2), body axes
%       13-15 Gyroscope bias (rad/s), body axes
%       16-18 GNSS position measurement bias (m, NED, Gauss-Markov;
%             only when EnableGNSSBiasStates)
%       19-21 GNSS velocity measurement bias (m/s, NED, constant
%             turn-on semantics; only when EnableGNSSVelocityBiasStates)
%
%   Attitude conventions follow the frozen Block 2 package:
%       - ZYX Euler angles, body-to-NED DCM
%       - quaternion export is scalar-first [w x y z]
%       - roll and yaw are carried continuous/unwrapped internally;
%         angular quantities are wrapped only for presentation and for
%         measurement residuals
%
%   Output fields:
%       .Count        - 15, 18 or 21
%       .Index        - struct of named 1-based indices
%       .Names        - Count x 1 cellstr of state names
%       .Units        - Count x 1 cellstr of SI units
%       .AttitudeOrder - 'ZYX'
%       .QuaternionOrder - 'wxyz'
%
%   INTERNAL function. Not part of the public Block 10 API. The public
%   API is EstimationConfig, DiscoverRuns, InspectRun,
%   RunStateReconstruction and GetEstimationReport.
%
%   See also: InitializeState, StateTransitionModel, MeasurementModel.

    if nargin < 1 || isempty(EnableGNSSBiasStates)
        EnableGNSSBiasStates = false;
    end

    if nargin < 2 || isempty(EnableGNSSVelocityBiasStates)
        EnableGNSSVelocityBiasStates = false;
    end

    Definition = struct();
    Definition.EnableGNSSBiasStates = logical(EnableGNSSBiasStates);
    Definition.EnableGNSSVelocityBiasStates = ...
        logical(EnableGNSSVelocityBiasStates);

    if Definition.EnableGNSSVelocityBiasStates && ...
            ~Definition.EnableGNSSBiasStates

        error( ...
            'Estimation:StateDefinition:VelocityBiasRequiresPositionBias', ...
            ['EnableGNSSVelocityBiasStates requires ', ...
             'EnableGNSSBiasStates = true (dimension map 15/18/21).']);

    end

    if Definition.EnableGNSSVelocityBiasStates
        Definition.Count = 21;
    elseif Definition.EnableGNSSBiasStates
        Definition.Count = 18;
    else
        Definition.Count = 15;
    end

    Definition.AttitudeOrder = 'ZYX';
    Definition.QuaternionOrder = 'wxyz';
    Definition.Index = struct( ...
        'pN', 1, 'pE', 2, 'pD', 3, ...
        'vN', 4, 'vE', 5, 'vD', 6, ...
        'roll', 7, 'pitch', 8, 'yaw', 9, ...
        'bax', 10, 'bay', 11, 'baz', 12, ...
        'bgx', 13, 'bgy', 14, 'bgz', 15);

    if Definition.EnableGNSSBiasStates
        Definition.Index.bgn = 16;
        Definition.Index.bge = 17;
        Definition.Index.bgd = 18;
    end

    if Definition.EnableGNSSVelocityBiasStates
        Definition.Index.bvn = 19;
        Definition.Index.bve = 20;
        Definition.Index.bvd = 21;
    end

    Definition.Names = { ...
        'pN_m'; 'pE_m'; 'pD_m'; ...
        'vN_mps'; 'vE_mps'; 'vD_mps'; ...
        'roll_rad'; 'pitch_rad'; 'yaw_rad'; ...
        'bax_mps2'; 'bay_mps2'; 'baz_mps2'; ...
        'bgx_radps'; 'bgy_radps'; 'bgz_radps'};

    Definition.Units = { ...
        'm'; 'm'; 'm'; ...
        'm/s'; 'm/s'; 'm/s'; ...
        'rad'; 'rad'; 'rad'; ...
        'm/s^2'; 'm/s^2'; 'm/s^2'; ...
        'rad/s'; 'rad/s'; 'rad/s'};

    Definition.Names = Definition.Names(:);
    Definition.Units = Definition.Units(:);

    if Definition.EnableGNSSBiasStates
        Definition.Names = [Definition.Names; ...
            {'bgn_m'; 'bge_m'; 'bgd_m'}];
        Definition.Units = [Definition.Units; ...
            {'m'; 'm'; 'm'}];
    end

    if Definition.EnableGNSSVelocityBiasStates
        Definition.Names = [Definition.Names; ...
            {'bvn_mps'; 'bve_mps'; 'bvd_mps'}];
        Definition.Units = [Definition.Units; ...
            {'m/s'; 'm/s'; 'm/s'}];
    end

    % Group spans for metric aggregation.
    Definition.Span = struct( ...
        'Position', 1:3, ...
        'Velocity', 4:6, ...
        'Attitude', 7:9, ...
        'AccelBias', 10:12, ...
        'GyroBias', 13:15);

    if Definition.EnableGNSSBiasStates
        Definition.Span.GNSSBias = 16:18;
    end

    if Definition.EnableGNSSVelocityBiasStates
        Definition.Span.GNSSVelocityBias = 19:21;
    end

end
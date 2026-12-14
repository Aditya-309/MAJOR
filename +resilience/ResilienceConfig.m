function Config = ResilienceConfig(varargin)
%RESILIENCECONFIG Block 11 navigation-resilience experiment configuration.
%
%   Config = RESILIENCECONFIG() returns the default experiment
%   configuration (schema version 1.0).
%
%   Config = RESILIENCECONFIG('Name', Value, ...) applies overrides using
%   the same name-value pattern as estimation.EstimationConfig. Field
%   paths use dot notation, e.g.
%       resilience.ResilienceConfig('MC.Enabled', true)
%
%   Configuration sections:
%       .SchemaVersion      - experiment schema version (persisted)
%       .ExperimentLabel    - free-text provenance label
%       .Source             - flight source (registered replay or new
%                             generation through the existing pipeline)
%       .Estimators         - {'EKF'}, {'UKF'} or {'EKF','UKF'}
%       .Branches           - which matched branches to execute
%       .Events             - degradation event list (see below)
%       .MC                 - multi-seed Monte Carlo settings
%       .Recovery           - recovery criteria (operational / accuracy)
%       .ModeMonitoring     - navigation-mode monitoring parameters
%       .Initialization     - initialization window used by the config
%                             validator (must stay GNSS-eligible)
%       .Output             - experiment root (default production/Resilience)
%       .Presets            - preset catalog (provenance-carrying)
%
%   Event schema (Config.Events(k)):
%       .Label      free text
%       .Type       'GNSSCompleteLoss' | 'GNSSIntermittent' |
%                   'GNSSPartialLoss' | 'GNSSCorruption' |
%                   'IMUDegradation' | 'MagnetometerDegradation'
%       .Start_s    window start (s, source timeline)
%       .End_s      window end (s, Inf = until flight end)
%       .Preset     preset name from the catalog ('' = custom)
%       .Params     type-specific parameters (SI units). Semantics are
%                   always recorded as additive or replacement.
%
%   Presets derive their magnitudes EXCLUSIVELY from documented values in
%   +noisemodels/SensorNoiseConfig.m (recorded per preset in the catalog).
%   No validated fault magnitude is invented; a preset magnitude may be
%   scaled only by an explicit user multiplier.
%
%   This function defines NO estimator behavior: Block 11 reuses the
%   existing Blocks 9/10 pipeline unchanged.
%
%   See also: ValidateExperimentConfig, BuildEventSchedule, RunExperiment.

    Config = struct();
    Config.Name = 'Block11ResilienceExperimentConfiguration';
    Config.SchemaVersion = '1.0';

    Config.ExperimentLabel = '';

    Config.Source = struct( ...
        'Mode', 'Registered', ...
        'RunID', '', ...
        'ScenarioSelector', 1, ...
        'NoiseSeed', 20261210, ...
        'Corruption', struct('GNSS', 0, 'IMU', 0, 'Airspeed', 0, ...
            'Magnetometer', 0), ...
        'ExperimentLabel', '');

    Config.Estimators = {'EKF'};

    Config.Branches = struct( ...
        'Reference', true, ...
        'IMUMag', true, ...
        'IMUOnly', true, ...
        'AllHealthy', true);

    Config.Events = struct( ...
        'Label', {}, 'Type', {}, 'Start_s', {}, 'End_s', {}, ...
        'Preset', {}, 'Params', {});

    Config.MC = struct('Enabled', false, 'Seeds', [], 'Parallel', false);

    Config.Recovery = struct( ...
        'Operational', struct('Enabled', false, 'Dwell_s', [], ...
            'MinAcceptedUpdates', []), ...
        'Accuracy', struct('Enabled', false, 'PositionBound_m', [], ...
            'VelocityBound_mps', [], 'Dwell_s', []));

    Config.ModeMonitoring = struct( ...
        'MonitoringInterval_samples', 3, ...
        'GNSSCadence_Hz', []);

    Config.Initialization = struct('InitWindow_s', 1.0);

    Config.Output = struct('Root', '', 'ExperimentID', '');

    Config.Presets = presetCatalog();

    if mod(nargin, 2) ~= 0

        error( ...
            'Resilience:ResilienceConfig:InvalidNameValueArguments', ...
            'Name-value arguments must be supplied in pairs.');

    end

    for k = 1:2:nargin

        Name = varargin{k};
        Value = varargin{k + 1};

        if ~(ischar(Name) || (isstring(Name) && isscalar(Name)))

            error( ...
                'Resilience:ResilienceConfig:InvalidParameterName', ...
                'Parameter names must be text scalars.');

        end

        Config = applyOverride(Config, char(Name), Value);

    end

end

function Config = applyOverride(Config, Name, Value)
%APPLYOVERRIDE Set Config.(dot path) = Value with an explicit error.

    Parts = strsplit(Name, '.');
    Target = Config;

    for i = 1:numel(Parts) - 1

        if ~isfield(Target, Parts{i})

            error( ...
                'Resilience:ResilienceConfig:UnknownParameter', ...
                'Unknown configuration parameter "%s".', Name);

        end

        Target = Target.(Parts{i});

    end

    if ~isfield(Target, Parts{end})

        error( ...
            'Resilience:ResilienceConfig:UnknownParameter', ...
            'Unknown configuration parameter "%s".', Name);

    end

    Target.(Parts{end}) = Value;
    Config = setNested(Config, Parts, Value);

end

function S = setNested(S, Parts, Value)
%SETNESTED Assign through a cell array of field names.

    if numel(Parts) == 1

        S.(Parts{1}) = Value;

    else

        S.(Parts{1}) = setNested(S.(Parts{1}), Parts(2:end), Value);

    end

end

function Presets = presetCatalog()
%PRESETCATALOG Fault presets derived from documented sensor parameters.
%
%   Every Magnitude below equals a documented parameter in
%   +noisemodels/SensorNoiseConfig.m (Source field names the parameter).
%   Magnitudes are one-sigma levels of the documented sensor-error model,
%   applied ADDITIVELY on top of the already-present realized sensor
%   noise; the additive semantics are recorded per experiment.

    NoiseCfg = noisemodels.SensorNoiseConfig();

    Presets = struct('Name', {}, 'AppliesTo', {}, 'Kind', {}, ...
        'Magnitude', {}, 'Unit', {}, 'Source', {}, 'Semantics', {});

    Presets(end + 1) = presetEntry('GNSSPositionBias_Horizontal', ...
        'GNSSCorruption', 'ConstantBias', ...
        [NoiseCfg.GNSS.BiasSigmaHorizontal_m, ...
         NoiseCfg.GNSS.BiasSigmaHorizontal_m, 0], 'm', ...
        'SensorNoiseConfig.GNSS.BiasSigmaHorizontal_m', 'Additive');

    Presets(end + 1) = presetEntry('GNSSPositionBias_Vertical', ...
        'GNSSCorruption', 'ConstantBias', ...
        [0, 0, NoiseCfg.GNSS.BiasSigmaVertical_m], 'm', ...
        'SensorNoiseConfig.GNSS.BiasSigmaVertical_m', 'Additive');

    Presets(end + 1) = presetEntry('GNSSPositionNoise_Horizontal', ...
        'GNSSCorruption', 'NoiseIncrease', ...
        [NoiseCfg.GNSS.HorizontalNoiseSigma_m, ...
         NoiseCfg.GNSS.HorizontalNoiseSigma_m, 0], 'm', ...
        'SensorNoiseConfig.GNSS.HorizontalNoiseSigma_m', 'Additive');

    Presets(end + 1) = presetEntry('GNSSPositionNoise_Vertical', ...
        'GNSSCorruption', 'NoiseIncrease', ...
        [0, 0, NoiseCfg.GNSS.VerticalNoiseSigma_m], 'm', ...
        'SensorNoiseConfig.GNSS.VerticalNoiseSigma_m', 'Additive');

    Presets(end + 1) = presetEntry('GNSSVelocityNoise', ...
        'GNSSCorruption', 'NoiseIncrease', ...
        repmat(NoiseCfg.GNSS.VelocityNoiseSigma_mps, 1, 3), 'mps', ...
        'SensorNoiseConfig.GNSS.VelocityNoiseSigma_mps', 'Additive');

    Presets(end + 1) = presetEntry('IMUAccelOffset', ...
        'IMUDegradation', 'Offset', ...
        repmat(NoiseCfg.IMU.AccelTurnOnBiasSigma_mps2, 1, 3), 'mps2', ...
        'SensorNoiseConfig.IMU.AccelTurnOnBiasSigma_mps2', 'Additive');

    Presets(end + 1) = presetEntry('IMUAccelNoise', ...
        'IMUDegradation', 'Noise', ...
        repmat(NoiseCfg.IMU.AccelInRunBiasSigma_mps2, 1, 3), 'mps2', ...
        'SensorNoiseConfig.IMU.AccelInRunBiasSigma_mps2', 'Additive');

    Presets(end + 1) = presetEntry('IMUAccelScaleFactor', ...
        'IMUDegradation', 'ScaleFactor', ...
        repmat(NoiseCfg.IMU.AccelScaleFactorSigma, 1, 3), '1', ...
        'SensorNoiseConfig.IMU.AccelScaleFactorSigma', 'Multiplicative');

    Presets(end + 1) = presetEntry('IMUGyroOffset', ...
        'IMUDegradation', 'Offset', ...
        repmat(NoiseCfg.IMU.GyroTurnOnBiasSigma_radps, 1, 3), 'radps', ...
        'SensorNoiseConfig.IMU.GyroTurnOnBiasSigma_radps', 'Additive');

    Presets(end + 1) = presetEntry('IMUGyroNoise', ...
        'IMUDegradation', 'Noise', ...
        repmat(NoiseCfg.IMU.GyroInRunBiasSigma_radps, 1, 3), 'radps', ...
        'SensorNoiseConfig.IMU.GyroInRunBiasSigma_radps', 'Additive');

    Presets(end + 1) = presetEntry('IMUGyroScaleFactor', ...
        'IMUDegradation', 'ScaleFactor', ...
        repmat(NoiseCfg.IMU.GyroScaleFactorSigma, 1, 3), '1', ...
        'SensorNoiseConfig.IMU.GyroScaleFactorSigma', 'Multiplicative');

    Presets(end + 1) = presetEntry('MagNoise', ...
        'MagnetometerDegradation', 'Noise', ...
        repmat(NoiseCfg.Magnetometer.NoiseSigma_uT * 1e-6, 1, 3), 'T', ...
        'SensorNoiseConfig.Magnetometer.NoiseSigma_uT (uT -> T)', ...
        'Additive');

    Presets(end + 1) = presetEntry('MagBias', ...
        'MagnetometerDegradation', 'Bias', ...
        repmat(NoiseCfg.Magnetometer.NoiseSigma_uT * 1e-6, 1, 3), 'T', ...
        'SensorNoiseConfig.Magnetometer.NoiseSigma_uT (uT -> T)', ...
        'Additive');

end

function Entry = presetEntry(Name, AppliesTo, Kind, Magnitude, Unit, ...
    Source, Semantics)
%PRESETENTRY One preset catalog entry.

    Entry = struct( ...
        'Name', Name, ...
        'AppliesTo', AppliesTo, ...
        'Kind', Kind, ...
        'Magnitude', Magnitude, ...
        'Unit', Unit, ...
        'Source', Source, ...
        'Semantics', Semantics);

end

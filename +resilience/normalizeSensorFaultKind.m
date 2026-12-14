function DeltaKind = normalizeSensorFaultKind(Kind)
%NORMALIZESENSORFAULTKIND Map documented sensor-fault kinds to engine kinds.
%
%   Deltakind = NORMALIZESENSORFAULTKIND(Kind) maps the user-facing
%   degradation vocabulary shared by the GUI, the preset catalog
%   (ResilienceConfig.Presets) and ValidateExperimentConfig onto the
%   delta vocabulary implemented by the degradation engine
%   (PrepareBranchSource/faultDelta). This is the SINGLE source of truth
%   for the accepted kind vocabulary: validator acceptance and engine
%   executability coincide by construction.
%
%   Documented IMU kinds:
%       'Noise'        additive noise increase        -> 'NoiseIncrease'
%       'Offset'       constant additive bias         -> 'ConstantBias'
%       'Drift'        ramping offset                 -> 'Ramp'
%       'ScaleFactor'  multiplicative constant coeff.  -> 'ConstantBias'
%                      (applied multiplicatively at the call site)
%   Documented magnetometer kinds:
%       'Noise'        -> 'NoiseIncrease'
%       'Bias'         -> 'ConstantBias'
%   Engine-native delta kinds ('ConstantBias', 'Ramp', 'NoiseIncrease',
%   'Outlier') pass through unchanged for custom configurations.
%
%   Errors with Resilience:normalizeSensorFaultKind:UnknownKind on any
%   other kind, so unsupported combinations fail loudly and early.

    switch char(Kind)

        case {'Noise', 'NoiseIncrease'}

            DeltaKind = 'NoiseIncrease';

        case {'Offset', 'Bias', 'ConstantBias'}

            DeltaKind = 'ConstantBias';

        case {'Drift', 'Ramp'}

            DeltaKind = 'Ramp';

        case 'ScaleFactor'

            DeltaKind = 'ConstantBias';

        case 'Outlier'

            DeltaKind = 'Outlier';

        otherwise

            error( ...
                'Resilience:normalizeSensorFaultKind:UnknownKind', ...
                'Unknown sensor fault kind "%s".', char(Kind));

    end

end

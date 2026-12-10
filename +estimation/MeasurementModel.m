function [zPredicted, Extra] = MeasurementModel(x, Type, Params)
%MEASUREMENTMODEL State-only measurement models for Block 10.
%
%   z = MEASUREMENTMODEL(x, Type, Params) returns the predicted
%   measurement vector of the given type for state x (15x1).
%
%   Types (exact strings):
%       'GNSSPosition'  - z = [pN; pE; pD] (m, local NED)
%       'GNSSVelocity'  - z = [vN; vE; vD] (m/s, local NED)
%       'MagneticField' - z = Cbn(eta)' * B_NED(p) (T, body axes)
%
%   Params is required for 'MagneticField' and supplies:
%       .Anchor     - run navigation origin (see ConvertLLA2NED)
%       .ModelYear  - WMM model epoch (2024; matches the simulator)
%   For the GNSS types Params may be empty.
%
%   [z, Extra] = MEASUREMENTMODEL(...) additionally returns
%   Extra.B_NED_T (the WMM reference vector in NED, T) for diagnostics.
%
%   The magnetic measurement model evaluates the WMM reference field at
%   the ESTIMATED position carried in the state (so the model is a
%   function of the state alone, which the filter's residual operation
%   requires) using MagneticReferenceNED - the same model, epoch and
%   call convention as the frozen simulator
%   (+sensormodels/GenerateIdealMagnetometer.m). The measured vector is
%   in the canonical Block 9 unit T.
%
%   INTERNAL function. Not part of the public Block 10 API.
%
%   See also: MeasurementJacobian, StateTransitionModel,
%   MagneticReferenceNED.

    Definition = estimation.StateDefinition( ...
        numel(x) > 15, numel(x) > 18);

    if ~(isnumeric(x) && isreal(x) && ...
            isequal(size(x), [Definition.Count, 1]) && all(isfinite(x)))

        error( ...
            'Estimation:MeasurementModel:InvalidState', ...
            'x must be a finite real %dx1 state vector.', ...
            Definition.Count);

    end

    if ~(ischar(Type) || (isstring(Type) && isscalar(Type)))

        error( ...
            'Estimation:MeasurementModel:InvalidType', ...
            'Type must be a character vector or scalar string.');

    end

    Type = char(Type);
    Idx = Definition.Index;
    Extra = struct('B_NED_T', []);

    switch Type

        case 'GNSSPosition'

            zPredicted = x(Idx.pN:Idx.pD);

            % Augmentation A1: the GNSS position measurement carries the
            % Gauss-Markov bias state when those states are enabled.
            if Definition.EnableGNSSBiasStates
                zPredicted = zPredicted + x(Idx.bgn:Idx.bgd);
            end

        case 'GNSSVelocity'

            zPredicted = x(Idx.vN:Idx.vD);

            % RC2 correction: the GNSS velocity measurement carries the
            % velocity bias state when those states are enabled (the
            % same convention as the A1 position bias above:
            % z = v + b_v, matching realistic = ideal + bias + noise).
            if Definition.EnableGNSSVelocityBiasStates
                zPredicted = zPredicted + x(Idx.bvn:Idx.bvd);
            end

        case 'MagneticField'

            if nargin < 3 || ~isstruct(Params) || ...
                    ~isfield(Params, 'Anchor') || ...
                    ~isfield(Params, 'ModelYear')

                error( ...
                    'Estimation:MeasurementModel:MissingParams', ...
                    ['MagneticField measurements require Params with ', ...
                     'Anchor and ModelYear.']);

            end

            eta = x(Idx.roll:Idx.yaw);

            % SPEED addendum 4C (user-approved): when the caller supplies
            % Params.B_NED_fixed (the WMM reference evaluated once per
            % update at the predicted mean position), the sigma points
            % reuse it instead of re-evaluating the geomagnetic model at
            % every position. Locally-constant-field approximation across
            % the sigma-point spread; effect ~1e-6 relative (disclosed).
            if isfield(Params, 'B_NED_fixed') && ~isempty(Params.B_NED_fixed)

                B_NED = Params.B_NED_fixed;

            else

                p = x(Idx.pN:Idx.pD);

                [Lat, Lon, Alt] = estimation.ConvertNED2LLA( ...
                    p(1), p(2), p(3), Params.Anchor);

                B_NED = estimation.MagneticReferenceNED( ...
                    Lat, Lon, Alt, Params.ModelYear);

            end

            Cbn = coordinates.Euler2DCM(eta(1), eta(2), eta(3));
            zPredicted = Cbn' * B_NED;
            Extra.B_NED_T = B_NED;

        otherwise

            error( ...
                'Estimation:MeasurementModel:UnknownType', ...
                'Unknown measurement type "%s".', ...
                Type);

    end

end

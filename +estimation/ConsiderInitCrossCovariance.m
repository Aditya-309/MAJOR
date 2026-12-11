function [Consider, P0] = ConsiderInitCrossCovariance( ...
        Consider, P0, Config, tState0_s, tPos_s)
%CONSIDERINITCROSSCOVARIANCE Seed the state-consider cross covariance.
%
%   [Consider, P0] = CONSIDERINITCROSSCOVARIANCE(Consider, P0, Config,
%   tState0_s, tPos_s) applies the initialization correlation between
%   the initial position error and the GNSS Gauss-Markov position bias
%   b_gm. The initialization position IS the GNSS measurement at tPos_s
%   (InitializeState: last eligible GNSS position at or before t_init),
%   so (dx = x_true - x_nominal):
%
%       x0(p) = z_pos = p_true(tPos) + b_gm(tPos) + n
%       dx_p  = p_true(tState0) - x0(p)
%             = -(b_gm(tPos) + n)     [plus the true motion between the
%                                      measurement time and the state
%                                      time, modelled by the propagation
%                                      and NOT by this prior]
%
%       Cov(dx_p(tState0), b_gm(tState0))
%           = -Cov(b(tPos), b(tState0))
%           = -exp(-|tPos_s - tState0_s|/tau) * diag(SigB^2)
%
%   The same prior structure already exists for the estimated GNSS
%   velocity-bias states in InitializeState (P0(v,b_v) = -Var(b)); the
%   consider block is its exact analogue.
%
%   Double-counting guard: the marginal P0 position block gains
%   diag(SigB^2) ONLY when it does not already carry the bias variance
%   (i.e. when the legacy IncludeBiasInR path is off). Pxc is a
%   correlation block and cannot double count a marginal.
%
%   The joint block stays PSD for |rho| <= 1:
%       [s_n^2 + s_b^2,  -rho s_b^2 ; .. , s_b^2]  has
%       det = s_b^2 s_n^2 + (1 - rho^2) s_b^4 >= 0.
%
%   INTERNAL function.

    if ~Consider.Enabled || ~Consider.UseGNSSBias
        return
    end

    Definition = Consider.Definition;
    Idx = Definition.Index;
    PosSpan = Idx.pN:Idx.pD;

    % GM correlation between the measurement time and the state time.
    rho = exp(-abs(tPos_s - tState0_s) / Consider.TauB);

    % Marginal: add the bias variance once (legacy R-inflated paths
    % already include it).
    NoiseGNSS = Config.Noise.GNSS;

    if ~(isfield(NoiseGNSS, 'IncludeBiasInR') && NoiseGNSS.IncludeBiasInR)
        P0(PosSpan, PosSpan) = P0(PosSpan, PosSpan) + ...
            diag(Consider.SigB .^ 2);
    end

    % Cross block: Cov(dx_p, b_gm) = -rho * Var(b).
    Consider.Pxc(PosSpan, 1:3) = -rho * diag(Consider.SigB .^ 2);

    Consider.InitCrossInfo = struct( ...
        'TimingCorrelation', rho, ...
        'tState0_s', tState0_s, ...
        'tPosSource_s', tPos_s, ...
        'MarginalBiasVarianceAdded', ...
        ~(isfield(NoiseGNSS, 'IncludeBiasInR') && NoiseGNSS.IncludeBiasInR), ...
        'SignConvention', 'dx = x_true - x_nominal; Cov(dx_p, b) = -rho*Var(b)', ...
        'DoubleCountingCheck', [ ...
            'P0 position marginal carries noise + bias variance once; ', ...
            'Pxc carries the correlation only.']);

end

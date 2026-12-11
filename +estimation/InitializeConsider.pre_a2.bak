function Consider = InitializeConsider(Definition, Config)
%INITIALIZECONSIDER Auxiliary consider-parameter channel.
%
%   Consider = INITIALIZIZECONSIDER(Definition, Config) builds the
%   auxiliary uncertainty propagation for the non-estimated consider
%   parameters (audit priority P1/P2; Schmidt-Kalman consider
%   treatment):
%
%       c = [b_gm (3); s_a (3); s_g (3)]
%
%       b_gm : GNSS position Gauss-Markov bias [m] (Block 5:
%              sigma = [0.30 0.30 0.45] m, tau = 60 s). The measurement
%              error of GNSS position contains b_gm directly.
%       s_a  : accelerometer scale factor (constant per flight; Block 5
%              sigma = 120 ppm). Enters the propagation multiplicatively.
%       s_g  : gyroscope scale factor (constant per flight; Block 5
%              sigma = 300 ppm). Enters the propagation multiplicatively.
%
%   These parameters are NOT estimated (their mean stays at zero): their
%   uncertainty and its cross-correlation with the state are propagated
%   so the state covariance honestly covers the errors they induce.
%   No estimated state is added (15/18/21-state model unchanged).
%
%   Consider fields:
%       .Enabled        - master switch (Config.Consider.Enable)
%       .UseGNSSBias    - b_gm channel active
%       .UseIMUScale    - s_a/s_g channels active
%       .Pc             - 9x9 consider covariance
%       .Pxc            - n x 9 state-consider cross covariance
%       .PhiB, QB       - GM propagation of b_gm (per step)
%       .SigB           - stationary sigma of b_gm
%       .SigA, SigG     - scale factor sigmas (fractional)
%
%   INTERNAL function.

    Consider = struct();
    Consider.Enabled = isfield(Config, 'Consider') && ...
        isfield(Config.Consider, 'Enable') && Config.Consider.Enable;
    Consider.UseGNSSBias = Consider.Enabled && ...
        Config.Consider.GNSSBias;
    Consider.UseIMUScale = Consider.Enabled && ...
        Config.Consider.IMUScaleFactor;

    n = Definition.Count;
    Consider.Pc = zeros(9, 9);
    Consider.Pxc = zeros(n, 9);

    % Block 5 GNSS bias model (stationary GM).
    Consider.SigB = Config.Noise.GNSS.BiasSigmaHorizontal_m * ...
        ones(3, 1);
    Consider.SigB(3) = Config.Noise.GNSS.BiasSigmaVertical_m;
    TauB = Config.Noise.GNSS.BiasCorrelationTime_s;

    Consider.PhiB = exp(-1 / TauB);   % per 1-s nominal; dt applied per step
    Consider.TauB = TauB;
    Consider.QBFactor = Consider.SigB .^ 2;   % stationary variance

    % Block 5 scale factors (constant per flight).
    Consider.SigA = 120e-6 * ones(3, 1);
    Consider.SigG = 300e-6 * ones(3, 1);

    if Consider.UseGNSSBias
        Consider.Pc(1:3, 1:3) = diag(Consider.SigB .^ 2);
    end

    if Consider.UseIMUScale
        Consider.Pc(4:6, 4:6) = diag(Consider.SigA .^ 2);
        Consider.Pc(7:9, 7:9) = diag(Consider.SigG .^ 2);
    end

    Consider.Definition = Definition;

    % The index map of the consider vector:
    Consider.IdxB = 1:3;
    Consider.IdxA = 4:6;
    Consider.IdxG = 7:9;

end
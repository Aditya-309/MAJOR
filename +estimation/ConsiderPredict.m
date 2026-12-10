function [PExtra, Consider] = ConsiderPredict(Consider, F, ...
        State, fHeld, wHeld, dt)
%CONSIDERPREDICT Propagate the consider channel over one predict step.
%
%   [PExtra, Consider] = CONSIDERPREDICT(Consider, F, State, fHeld,
%   wHeld, dt) propagates the consider covariance and the state-consider
%   cross covariance across one propagation interval and returns the
%   covariance contribution PExtra the caller must ADD to the toolbox
%   predict result:
%
%       P_after = P_toolbox + PExtra
%
%   Derivation (joint error propagation, first order):
%       dxc' = F dxc + G_sf dc_sf + w
%       dc'  = Phi_c dc + w_c           (b_gm: GM; scale factors: const)
%
%       Pc'   = Phi_c Pc Phi_c' + Qc
%       Pxc'  = F Pxc Phi_c' + G_sf Pc_sf Phi_c'
%       Extra = G_sf Pc_sf G_sf' + (F Pxc_sf) G_sf'
%                                + G_sf (F Pxc_sf)'
%
%   G_sf maps the scale factors into the state increment over dt:
%       dv += dt .* fHeld .* s_a
%       dp += dt^2/2 .* fHeld .* s_a
%       datt += dt .* T(eta) .* (wHeld .* s_g)
%
%   INTERNAL function.

    Definition = Consider.Definition;
    Idx = Definition.Index;

    if ~Consider.Enabled
        PExtra = zeros(Definition.Count);
        return
    end

    n = Definition.Count;

    % GM propagation of the GNSS bias block (Phi = exp(-dt/tau)).
    Phi = exp(-dt / Consider.TauB);
    Pc = Consider.Pc;
    PcB = Pc(1:3, 1:3);
    PcB = Phi ^ 2 * PcB + (1 - Phi ^ 2) * diag(Consider.QBFactor);
    Pc(1:3, 1:3) = PcB;

    % Scale-factor injection matrix G_sf (n x 6).
    Gsf = zeros(n, 6);
    f = fHeld(:);
    w = wHeld(:);

    if Consider.UseIMUScale

        for i = 1:3
            Gsf(Idx.pN - 1 + i, i) = f(i) * dt ^ 2 / 2;
            Gsf(Idx.vN - 1 + i, i) = f(i) * dt;
        end

        % Euler-rate sensitivity T(eta) * diag(w) * dt for gyro SF.
        Teta = eulerRateMatrix(State(Idx.roll), State(Idx.pitch));
        GAtt = Teta * diag(w) * dt;

        for i = 1:3
            Gsf(Idx.roll:Idx.yaw, 3 + i) = GAtt(:, i);
        end

    end

    % Cross-covariance propagation.
    PhiC = eye(9);
    PhiC(1:3, 1:3) = Phi * eye(3);

    Pxc = Consider.Pxc;
    PxcSf = Pxc(:, 4:9);
    PxcNew = F * Pxc * PhiC' + Gsf * Pc(4:9, :);

    PExtra = Gsf * Pc(4:9, 4:9) * Gsf' + ...
        (F * PxcSf) * Gsf' + Gsf * (F * PxcSf)';

    PExtra = (PExtra + PExtra') / 2;

    Consider.Pc = (Pc + Pc') / 2;
    Consider.Pxc = PxcNew;

end

function T = eulerRateMatrix(roll, pitch)
%EULERRATEMATRIX Body rate to Euler angle rate: eta_dot = T(eta)*omega.
    cr = cos(roll);
    sr = sin(roll);
    cp = cos(pitch);
    tp = tan(pitch);

    if abs(cp) < 1e-6
        cp = 1e-6 * sign(cp + (cp == 0));
    end

    T = [ ...
        1, sr * tp, cr * tp; ...
        0, cr, -sr; ...
        0, sr / cp, cr / cp];
end
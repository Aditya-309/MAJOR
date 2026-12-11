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
%   Error convention (consistent with the production update
%   x <- x + K*nu): dx = x_true - x_nominal. Measurement errors contain
%   the consider parameters additively (GNSS position: +b_gm).
%
%   Joint error propagation (first order):
%       dxc' = F dxc + G_sf dc_sf + w
%       dc'  = Phi_c dc + w_c           (b_gm: GM; scale factors: const)
%
%       Pc'   = Phi_c Pc Phi_c' + Qc
%       Pxc'  = F Pxc Phi_c' + G_sf(:,4:9) Pc_sf Phi_c'
%       Extra = G_sf_sf Pc_sf G_sf_sf'
%             + (F Pxc_sf) G_sf_sf' + G_sf_sf (F Pxc_sf)'
%
%   G_sf_sf is the scale-factor injection of the ACTUAL production
%   StateTransitionModel (verified by finite differences, see
%   TestConsiderChannel K4):
%       v  <- v + (Cbn * (f .* (1 + s_a)) + g) * dt
%            => dv/ds_a = dt * Cbn * diag(f_body)      [BODY-to-NED]
%       p  <- p + v_old * dt  (explicit Euler on the OLD velocity)
%            => one-step dp/ds_a = 0; the force-induced position error
%               enters on subsequent steps through the p-v coupling of
%               F (matches the model exactly; a dt^2/2 term would be
%               inconsistent with the production discretization).
%       eta <- eta + T(eta) * (w .* (1 + s_g)) * dt
%            => deta/ds_g = dt * T(eta) * diag(w_body)
%
%   fHeld/wHeld are BODY-frame specific force [m/s^2] and body angular
%   rate [rad/s] as consumed by StateTransitionModel.
%
%   First-order approximations (documented, not exact nonlinear
%   equivalence): G_sf is evaluated at the held inputs and nominal
%   attitude of the current step; the consider parameters' effect on
%   higher-order terms of the integration is neglected (O(dt^2)).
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

    % Scale-factor injection matrix G_sf_sf (n x 6), body-to-NED rotated.
    Gsf = zeros(n, 6);
    f = fHeld(:);
    w = wHeld(:);

    if Consider.UseIMUScale

        roll = State(Idx.roll);
        pitch = State(Idx.pitch);
        yaw = State(Idx.yaw);

        % Body-to-NED DCM (ZYX), the same transform the production
        % StateTransitionModel applies to the specific force.
        Cbn = coordinates.Euler2DCM(roll, pitch, yaw);

        % Accelerometer scale factors: dv = dt * Cbn * diag(f) * s_a.
        % Position rows are zero (see header; F carries v -> p).
        Gsf(Idx.vN:Idx.vD, 1:3) = dt * Cbn * diag(f);

        % Gyroscope scale factors: deta = dt * T(eta) * diag(w) * s_g.
        Teta = eulerRateMatrix(roll, pitch);
        Gsf(Idx.roll:Idx.yaw, 4:6) = dt * Teta * diag(w);

    end

    % Cross-covariance propagation. Gsf columns 1:3 = accel SF (s_a),
    % 4:6 = gyro SF (s_g); these are the s_a/s_g columns of the full
    % G_sf = [0 Gsf] (the b_gm channel has no direct injection).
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
%EULERRATEMATRIX Body rate to ZYX Euler angle rate: eta_dot = T(eta)*omega.
%   Identical singularity handling to the production
%   StateTransitionModel: pitch is clamped to +/-(pi/2 - 1e-6) before
%   the transformation is formed.
    if abs(pitch) >= pi / 2 - 1e-6
        if pitch > 0
            pitch = pi / 2 - 1e-6;
        else
            pitch = -pi / 2 + 1e-6;
        end
    end

    cr = cos(roll);
    sr = sin(roll);
    cp = cos(pitch);
    tp = tan(pitch);

    T = [ ...
        1, sr * tp, cr * tp; ...
        0, cr, -sr; ...
        0, sr / cp, cr / cp];
end

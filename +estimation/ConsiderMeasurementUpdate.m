function [State, P, Consider, S, NIS] = ConsiderMeasurementUpdate( ...
        State, P, Consider, z, zPredicted, H, R, SIn)
%CONSIDERMEASUREMENTUPDATE Exact joint consider update (GNSS position).
%
%   [State, P, Consider, S, NIS] = CONSIDERMEASUREMENTUPDATE(State, P,
%   Consider, z, zPredicted, H, R, SIn) performs the measurement update
%   for a measurement whose error contains a consider parameter directly
%   (GNSS position: error = H*dx + b_gm + n, n ~ N(0, R_white)), with
%   dx = x_true - x_nominal and the production update convention
%   x <- x + K*nu:
%
%       Hc    = [I3 0 0]        (b_gm rows of the consider vector)
%       S     = H P H' + H Pxc Hc' + Hc Pxc' H' + Hc Pc Hc' + R
%       Kx    = (P H' + Pxc Hc') S^-1
%       x    <- x + Kx * nu
%       P    <- P - Kx S Kx'
%       Pxc  <- Pxc - Kx S Kc',  Kc = (Pxc' H' + Pc Hc') S^-1
%
%   SIn (optional) supplies the innovation covariance already computed
%   by the caller from the TOOLBOX filter's own moments (sigma-point
%   moments for the UKF) plus the consider terms. When supplied it is
%   used verbatim for the gains; for GNSS position h is linear in the
%   states, so SIn and the analytical expression above are identical and
%   the update is exact for both filters. For a nonlinear h this would
%   be a documented first-order state-consider coupling.
%
%   Classic Schmidt treatment: the consider mean stays frozen at zero,
%   so Pc is NOT conditioned by the measurement (only Pxc is).
%   Conditioning Pc would understate the state uncertainty of the
%   frozen-mean estimator (verified: coverage collapses - see
%   TestConsiderChannel K2).
%
%   INTERNAL function.

    nu = z(:) - zPredicted(:);
    Hc = zeros(3, 9);
    Hc(:, 1:3) = eye(3);

    Pxc = Consider.Pxc;
    Pc = Consider.Pc;

    if nargin >= 8 && ~isempty(SIn)
        S = (SIn + SIn') / 2;
    else
        S = H * P * H' + H * Pxc * Hc' + Hc * Pxc' * H' + ...
            Hc * Pc * Hc' + R;
        S = (S + S') / 2;
    end

    W = S \ eye(3);
    Kx = (P * H' + Pxc * Hc') * W;    % n x 3
    Kc = (Pxc' * H' + Pc * Hc') * W;  % 9 x 3

    NIS = nu' * (W * nu);

    State = State + Kx * nu;
    P = P - Kx * S * Kx';
    P = (P + P') / 2;

    % Classic Schmidt consider treatment: the consider parameter mean
    % stays frozen at zero, so its covariance is NOT conditioned by the
    % measurement (only the cross covariance is).
    Consider.Pxc = Pxc - Kx * S * Kc';

end

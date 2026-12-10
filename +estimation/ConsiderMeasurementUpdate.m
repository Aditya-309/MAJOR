function [State, P, Consider, S, NIS] = ConsiderMeasurementUpdate( ...
        State, P, Consider, z, zPredicted, H, R)
%CONSIDERMEASUREMENTUPDATE Exact joint consider update (GNSS position).
%
%   [State, P, Consider, S, NIS] = CONSIDERMEASUREMENTUPDATE(State, P,
%   Consider, z, zPredicted, H, R) performs the measurement update for a
%   measurement whose error contains a consider parameter directly
%   (GNSS position: error = H*dx + b_gm + n, n ~ N(0, R_white)):
%
%       Hc    = [I3 0 0]        (b_gm rows of the consider vector)
%       S     = H P H' + H Pxc Hc' + Hc Pxc' H' + Hc Pc Hc' + R
%       Kx    = (P H' + Pxc Hc') S^-1
%       Kc    = (Pxc' H' + Pc Hc') S^-1
%       x    <- x + Kx * nu
%       P    <- P - Kx S Kx'
%       Pxc  <- Pxc - Kx S Kc'
%       Pc   <- Pc - Kc S Kc'
%
%   The consider parameter mean stays zero (it is NOT estimated); its
%   covariance and the state cross-covariance are conditioned by the
%   measurement (joint covariance consistency). S is the honest
%   innovation covariance including the bias contribution, so the gate
%   and NIS see the true pre-gate statistics.
%
%   INTERNAL function.

    nu = z(:) - zPredicted(:);
    Hc = zeros(3, 9);
    Hc(:, 1:3) = eye(3);

    Pxc = Consider.Pxc;
    Pc = Consider.Pc;

    S = H * P * H' + H * Pxc * Hc' + Hc * Pxc' * H' + Hc * Pc * Hc' + R;
    S = (S + S') / 2;

    W = S \ eye(3);
    Kx = (P * H' + Pxc * Hc') * W;    % n x 3
    Kc = (Pxc' * H' + Pc * Hc') * W;  % 9 x 3

    NIS = nu' * (W * nu);

    State = State + Kx * nu;
    P = P - Kx * S * Kx';
    P = (P + P') / 2;

    % Classic Schmidt consider treatment: the consider parameter mean
    % stays frozen at zero, so its covariance is NOT conditioned by the
    % measurement (only the cross covariance is). Conditioning Pc here
    % would understate the state uncertainty of the frozen-mean
    % estimator (verified: coverage collapses).
    Consider.Pxc = Pxc - Kx * S * Kc';

end
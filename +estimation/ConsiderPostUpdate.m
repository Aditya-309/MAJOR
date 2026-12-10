function Consider = ConsiderPostUpdate(Consider, P, H, S)
%CONSIDERPOSTUPDATE Consider cross-covariance after a toolbox update.
%
%   Consider = CONSIDERPOSTUPDATE(Consider, P, H, S) applies the
%   consider-channel half of a measurement update that the toolbox
%   performed with correct() (measurement errors WITHOUT direct consider
%   content: magnetometer, GNSS velocity). The toolbox has already
%   updated the state and P; this call updates the auxiliary channel:
%
%       K0  = P H' S^-1              (first-order toolbox gain)
%       Kc  = Pxc' H' S^-1
%       Pxc <- Pxc - K0 S Kc'  = (I - K0 H) Pxc - K0 Hc Pc ... (Hc = 0)
%       Pc  <- Pc - Kc S Kc'
%
%   For these measurement types Hc = 0, so the update reduces to
%   Pxc <- Pxc - P H' S^-1 H Pxc and the corresponding Pc conditioning.
%   First order in the auxiliary channel only; the native recursion is
%   untouched.
%
%   INTERNAL function.

    if ~Consider.Enabled
        return
    end

    Pxc = Consider.Pxc;

    W = S \ eye(size(S, 1));
    PxcNew = Pxc - P * H' * (W * (H * Pxc));

    % Pc is NOT conditioned (Schmidt consider treatment - see
    % ConsiderMeasurementUpdate).
    Consider.Pxc = PxcNew;

end
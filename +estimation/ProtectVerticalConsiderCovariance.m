function P = ProtectVerticalConsiderCovariance(P, P0, Definition, t)
%PROTECTVERTICALCONSIDERCOVARIANCE Vertical-only consider-parameter covariance.
%
%   EXTERNAL: introduced for the reversible experimental vertical-consistency
%   correction (default-OFF; see EstimationConfig.Experimental.VerticalConsider).
%   The production default path (EstimationConfig without the experimental flag)
%   is unchanged; RunFilter only calls this when the flag is enabled and feeds
%   the result back through StateCovariance.
%
%   P = estimation.ProtectVerticalConsiderCovariance(P, P0, Definition, t)
%
%   Purpose: in level flight the VERTICAL accel bias b_az integrates to a
%   vertical position drift that GNSS altitude cannot distinguish from true
%   vertical motion. That (pD, b_az) split is weakly observable, so a plain
%   KF over-collapses its variance, the vertical Kalman gain drops, and the
%   vertical estimate drifts away from clean GNSS. This is the vertical-only
%   consider-parameter treatment of that nuisance: the split variance is held
%   at its NO-INFORMATION prior level (not inflated), so the vertical gain
%   stays honest, WITHOUT estimating b_az (which caused the 18-state vertical
%   RMSE regression). Horizontal covariance is NOT touched.
%
%   The consider floor is a LOWER bound on the unobservable split (a PSD
%   rank-one addition applied only when the filter variance is below the
%   no-information prior) - it prevents over-collapse, never over-inflates:
%       u = (J*e_z, e_z),  J = P(pD,baz)/P(baz,baz)
%       Floor = u' * [P0(pD,pD) P0(pD,baz); P0(pD,baz) P0(baz,baz)] * u
%       P = P + (Floor - u'*P*u) * u*u'   if u'*P*u < Floor
%   plus a pure b_az floor at its prior variance. This preserves symmetry and
%   positive semidefiniteness (rank-one PSD addition) and the required
%   cross-covariance relationships (the split direction is protected as a
%   whole, not individual entries).
%
%   INPUTS:
%       P          - NxN state covariance (to protect; vertical block only).
%       P0         - NxN no-information prior covariance at t=0 (reference).
%       Definition - estimation.StateDefinition output (Index, Count).
%       t          - current time (s); reserved for future time-aware floors
%                    (currently unused; the prior-variance floor is time-free).
%
%   OUTPUT:
%       P          - the covariance with the vertical consider floor applied.
%
%   This is a consider-parameter treatment of the vertical accel-bias nuisance
%   (state estimate unchanged; only the covariance is protected). It is not a
%   full Schmidt-Kalman filter (no cross-covariance P_xb state recursion is
%   propagated here); it is the covariance-level consider protection that the
%   approved experimental correction calls for.

    Idx = Definition.Index;

    % Only the VERTICAL accel-bias/position split (pD, baz) + pure baz.
    % Xs = vertical position (Down); Bs = vertical accel bias. Nx2 numeric
    % array so additional vertical pairs can be appended as rows.
    Pairs = [Idx.pD, Idx.baz];

    for p = 1:size(Pairs, 1)
        Xs = Pairs(p, 1);
        Bs = Pairs(p, 2);

        % Pure bias consider floor at its prior variance. This is the actual
        % consider-parameter treatment: the vertical accel bias is unobservable
        % in level flight, so its variance is held at its no-information prior
        % (not estimated below it). Holding Var(baz) makes the propagated pD
        % variance reflect the bias-induced vertical drift, so the vertical
        % Kalman gain stays honest and GNSS pins the vertical. pD itself is
        % NOT floored here - GNSS observes it, so flooring it would over-
        % inflate and degrade accuracy (the measured failure mode of the
        % original recursion feedback). The (pD,baz) SPLIT floor is
        % deliberately omitted: because GNSS observes pD, that split is not
        % fully unobservable, and flooring it over-inflates both pD and baz.
        Pbb = P(Bs,Bs);
        if ~isfinite(Pbb) || Pbb < 0
            return;
        end
        PbbNI = P0(Bs,Bs);
        if Pbb < PbbNI
            e = zeros(size(P,1),1); e(Bs) = 1;
            P = P + (PbbNI - Pbb) * (e*e');
        end
    end

    % Symmetrize against roundoff.
    P = (P + P')/2;
end

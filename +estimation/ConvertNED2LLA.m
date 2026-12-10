function [Latitude_rad, Longitude_rad, Altitude_m] = ConvertNED2LLA(North, East, Down, Anchor)
%CONVERTNED2LLA Convert local NED coordinates back to geodetic LLA.
%
%   [Lat, Lon, Alt] = CONVERTNED2LLA(N, E, D, Anchor) is the exact
%   inverse of ConvertLLA2NED relative to the same anchor: flat local
%   NED (m) to WGS-84 geodetic (rad, rad, m):
%
%       Alt = Alt0 - D
%       lat = lat0 + N / (M(lat_mid) + h_mid)
%       lon = lon0 + E / ((Np(lat_mid) + h_mid) * cos(lat_mid))
%
%   with h_mid = (Alt + Alt0)/2 and lat_mid = (lat + lat0)/2 solved by
%   fixed-point iteration (the curvature radii vary by less than 0.1%
%   over the supported travel angles, so the iteration converges to
%   machine precision in a few steps). Vectorized.
%
%   HISTORY (defect fix, 2026-12-09, Evidence/VERTFIX_2026-12-09): the
%   previous implementation inverted the exact curved tangent-plane
%   projection (coordinates.NED2ECEF + coordinates.ECEF2LLA); see
%   ConvertLLA2NED for the frame-consistency rationale and the measured
%   defect. The two functions are exact inverses of each other in both
%   versions.
%
%   INTERNAL function. Not part of the public Block 10 API.
%
%   See also: ConvertLLA2NED, MeasurementModel.

    if ~(isstruct(Anchor) && isscalar(Anchor) && ...
            isfield(Anchor, 'Latitude_rad') && ...
            isfield(Anchor, 'Longitude_rad') && ...
            isfield(Anchor, 'Altitude_m'))

        error( ...
            'Estimation:ConvertNED2LLA:InvalidAnchor', ...
            ['Anchor must be a scalar structure with Latitude_rad, ', ...
             'Longitude_rad and Altitude_m fields.']);

    end

    if ~(isequal(size(North), size(East)) && ...
            isequal(size(North), size(Down)))

        error( ...
            'Estimation:ConvertNED2LLA:InputSizeMismatch', ...
            'N, E and D must have identical dimensions.');

    end

    Altitude_m = Anchor.Altitude_m - Down;
    AltMid = (Altitude_m + Anchor.Altitude_m) / 2;

    % Fixed-point solve for lat_mid = (lat + lat0)/2. Start at the
    % anchor latitude; convergence is immediate for the supported
    % travel angles and is bounded by 8 iterations regardless.
    LatMid = repmat(Anchor.Latitude_rad, size(North));

    for Iteration = 1:8

        [MeridianRadius_m, ~] = curvatureRadii(LatMid);
        Latitude_rad = Anchor.Latitude_rad + ...
            North ./ (MeridianRadius_m + AltMid);
        LatMidNew = (Latitude_rad + Anchor.Latitude_rad) / 2;

        if max(abs(LatMidNew - LatMid), [], 'all') < 1e-15
            LatMid = LatMidNew;
            break
        end

        LatMid = LatMidNew;

    end

    [~, PrimeVerticalRadius_m] = curvatureRadii(LatMid);
    Longitude_rad = Anchor.Longitude_rad + East ./ ...
        ((PrimeVerticalRadius_m + AltMid) .* cos(LatMid));

end

function [M, Np] = curvatureRadii(Latitude_rad)
%CURVATURERADI WGS-84 meridian and prime-vertical radii of curvature.
%
%   Textbook definitions evaluated from the FROZEN Block 2 constants
%   (coordinates.WGS84 instance properties; its static methods are not
%   callable from a packaged classdef - demonstrated, Block 2 frozen):
%       Np = a / sqrt(1 - e2 sin^2(phi))
%       M  = a (1 - e2) / (1 - e2 sin^2(phi))^(3/2)

    wgs = coordinates.WGS84();
    a = wgs.SemiMajorAxis;
    e2 = wgs.FirstEccentricitySquared;

    SinSquared = sin(Latitude_rad) .^ 2;
    Denominator = 1 - e2 .* SinSquared;

    Np = a ./ sqrt(Denominator);
    M = a .* (1 - e2) ./ (Denominator .^ 1.5);

end

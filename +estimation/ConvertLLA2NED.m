function [North, East, Down] = ConvertLLA2NED(Latitude_rad, Longitude_rad, Altitude_m, Anchor)
%CONVERTLLA2NED Convert geodetic coordinates to local NED about an anchor.
%
%   [N,E,D] = CONVERTLLA2NED(Lat, Lon, Alt, Anchor) converts WGS-84
%   geodetic coordinates (rad, rad, m) to the FLAT local NED frame
%   anchored at the anchor geodetic point:
%
%       N = (lat - lat0) * (M(lat_mid) + h_mid)   [meridian arc, m]
%       E = (lon - lon0) * (Np(lat_mid) + h_mid) * cos(lat_mid)   [m]
%       D = -(Alt - Alt0)                         [m, down positive]
%
%   where lat_mid = (lat + lat0)/2, h_mid = (Alt + Alt0)/2 and M, Np are
%   the WGS-84 meridian and prime-vertical radii of curvature evaluated
%   at lat_mid. This is the frame in which the estimator's process model
%   (StateTransitionModel: p_dot = v, documented flat-Earth "local NED
%   frame anchored at the run navigation origin") and the GNSS velocity
%   stream (frozen Block 4 GenerateIdealGNSS: vNED = Cbn * v_body,
%   local-level rates) are mutually consistent: d(position)/dt equals
%   the local-level NED velocity to second order in the travel angles.
%
%   Anchor is a struct with fields Latitude_rad, Longitude_rad and
%   Altitude_m (the run navigation origin established by InitializeState
%   at the first eligible GNSS fix).
%
%   Vectorized over Lat/Lon/Alt (equal-sized arrays).
%
%   HISTORY (defect fix, 2026-12-09, Evidence/VERTFIX_2026-12-09): this
%   function previously returned the exact CURVED tangent-plane
%   projection (coordinates.LLA2ECEF + coordinates.ECEF2NED). The
%   tangent-plane Down coordinate accumulates the Earth-curvature drop
%   d^2/(2R) with horizontal range (measured 26.67 m at 18.4 km on S1,
%   matching the analytic 26.52 m), which the flat propagation
%   p += v*dt cannot reproduce: on S1 the vertical GNSS-position
%   measurement drifted quadratically while the altitude stayed bounded
%   (1493.7-1513.2 m), the filter chased it with 19.4 m of
%   measurement-update jumps while its own velocity integrated to
%   -1.4 m, the vertical covariance collapsed to its small-Q Riccati
%   floor and the gain died. The drop is a FRAME artifact, not
%   navigation error; the flat local-NED definition above removes it
%   while keeping every declared project convention (NED/WGS-84,
%   down-positive, SI, anchor-anchored).
%
%   The curvature radii are computed from the FROZEN Block 2 constants
%   (coordinates.WGS84 properties) because that class's static helper
%   methods meridianRadius/primeVerticalRadius do not resolve inside the
%   packaged classdef (demonstrated defect, Block 2 frozen - see the
%   evidence folder). The formulas are the textbook WGS-84 definitions.
%
%   INTERNAL function. Not part of the public Block 10 API.
%
%   See also: InitializeState, MeasurementModel, ConvertNED2LLA.

    if ~(isstruct(Anchor) && isscalar(Anchor) && ...
            isfield(Anchor, 'Latitude_rad') && ...
            isfield(Anchor, 'Longitude_rad') && ...
            isfield(Anchor, 'Altitude_m'))

        error( ...
            'Estimation:ConvertLLA2NED:InvalidAnchor', ...
            ['Anchor must be a scalar structure with Latitude_rad, ', ...
             'Longitude_rad and Altitude_m fields.']);

    end

    if ~(isequal(size(Latitude_rad), size(Longitude_rad)) && ...
            isequal(size(Latitude_rad), size(Altitude_m)))

        error( ...
            'Estimation:ConvertLLA2NED:InputSizeMismatch', ...
            'Lat, Lon and Alt must have identical dimensions.');

    end

    LatMid = (Latitude_rad + Anchor.Latitude_rad) / 2;
    AltMid = (Altitude_m + Anchor.Altitude_m) / 2;

    [MeridianRadius_m, PrimeVerticalRadius_m] = ...
        curvatureRadii(LatMid);

    North = (Latitude_rad - Anchor.Latitude_rad) .* ...
        (MeridianRadius_m + AltMid);
    East = (Longitude_rad - Anchor.Longitude_rad) .* ...
        (PrimeVerticalRadius_m + AltMid) .* cos(LatMid);
    Down = -(Altitude_m - Anchor.Altitude_m);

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

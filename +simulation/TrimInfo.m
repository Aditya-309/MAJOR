function info = TrimInfo(T)
%TRIMINFO Detect a verified simulator initialization/trim reset in a track.
% Display guidance only: no sample is ever smoothed, spliced, clipped or
% removed. Criterion (deterministic, applied per source): inside 0.5-5 s a
% single-sample position step above 20 m with an altitude step above 5 m is
% the initialization trim reset. The boundary is the first sample after the
% jump; histories are not assumed to share identical trim behavior.
t = T.Time_s(:); p = T.P;
info = struct('Verified', false, 'Time_s', nan, 'Jump_m', 0, 'AltitudeJump_m', 0, ...
    'Note', 'No verified initialization reset in this track; the complete history is shown.');
d = vecnorm(diff(p), 2, 2); dh = abs(diff(p(:, 3)));
w = find(t(2:end) >= 0.5 & t(2:end) <= 5 & d > 20 & dh > 5);
if isempty(w), return; end
[~, k] = max(d(w)); i = w(k);
info.Verified = true; info.Time_s = t(i + 1);
info.Jump_m = d(i); info.AltitudeJump_m = dh(i);
info.Note = sprintf(['Verified initialization reset: at %.2f s the simulator trim step moves position %.4g m ', ...
    'and altitude %.4g m in one recorded sample. Timeline and stored data keep absolute simulation time; ', ...
    'After trim only hides the earlier display.'], info.Time_s, d(i), dh(i));
end

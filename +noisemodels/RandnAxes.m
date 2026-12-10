function M = RandnAxes(Streams, Rows)
%RANDNAXES Draw an Rows-by-K standard-normal matrix, one column per stream.
%
%   M = RandnAxes(Streams, Rows)
%
%   Column i of M is randn(Streams{i}, Rows, 1), so each axis draws from
%   its own independent stream (B1/B4). Streams is a 1xK cell of
%   RandStream objects as returned by MakeAxisStreams. For Rows == 1 the
%   result is a 1xK row vector (matches the randn(Stream, 1, 3) idiom).

    if nargin ~= 2
        error( ...
            'ASRTE:RandnAxes:InvalidInputCount', ...
            'RandnAxes requires Streams and Rows.');
    end

    if ~iscell(Streams) || isempty(Streams)
        error( ...
            'ASRTE:RandnAxes:InvalidStreams', ...
            'Streams must be a nonempty cell array of RandStreams.');
    end

    if ~(isnumeric(Rows) && isscalar(Rows) && Rows >= 1 && Rows == floor(Rows))
        error( ...
            'ASRTE:RandnAxes:InvalidRows', ...
            'Rows must be a positive integer scalar.');
    end

    NumAxes = numel(Streams);
    M = zeros(Rows, NumAxes);

    for AxisIndex = 1:NumAxes
        M(:, AxisIndex) = randn(Streams{AxisIndex}, Rows, 1);
    end

end

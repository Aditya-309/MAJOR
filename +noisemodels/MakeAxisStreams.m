function Streams = MakeAxisStreams(BaseSeed, StreamKey, NumAxes)
%MAKEAXISSTREAMS Build independent per-axis RandStreams for one channel.
%
%   Streams = MakeAxisStreams(BaseSeed, StreamKey, NumAxes)
%
%   Returns a 1xNumAxes cell of independent RandStream('mt19937ar')
%   objects, axis i seeded with DeriveStreamSeed(BaseSeed, StreamKey, i).
%   Distinct channels/axes therefore never replay the same sequence
%   (B1/B4) while remaining bit-reproducible for a fixed BaseSeed (B2/B3).
%
%   A local stream list never touches MATLAB's global RNG state.

    if nargin ~= 3
        error( ...
            'ASRTE:MakeAxisStreams:InvalidInputCount', ...
            'MakeAxisStreams requires BaseSeed, StreamKey, NumAxes.');
    end

    if ~(isnumeric(NumAxes) && isscalar(NumAxes) && ...
            NumAxes >= 1 && NumAxes == floor(NumAxes))
        error( ...
            'ASRTE:MakeAxisStreams:InvalidNumAxes', ...
            'NumAxes must be a positive integer scalar.');
    end

    Streams = cell(1, NumAxes);

    for AxisIndex = 1:NumAxes
        SubSeed = noisemodels.DeriveStreamSeed( ...
            BaseSeed, StreamKey, AxisIndex);
        Streams{AxisIndex} = RandStream( ...
            'mt19937ar', ...
            'Seed', double(SubSeed));
    end

end

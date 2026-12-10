function SubSeed = DeriveStreamSeed(BaseSeed, StreamKey, AxisIndex)
%DERIVESTREAMSEED Deterministic per-(channel, axis) RNG seed derivation.
%
%   SubSeed = DeriveStreamSeed(BaseSeed, StreamKey, AxisIndex)
%
%   Block 5 correction B1: every sensor channel and axis must use its own
%   independent deterministic random stream so that distinct channels do
%   not accidentally replay the same sequence (B4) while the whole
%   realization stays exactly reproducible for a fixed base seed (B2/B3).
%
%   The sub-seed is derived by an EXACT integer polynomial hash (Horner
%   form, modulus 2^32) of the stream key string, mixed with the axis
%   index and the base seed. All arithmetic stays well below 2^53 so the
%   result is bit-exact in IEEE double and therefore identical on every
%   run and every MATLAB session:
%
%       H = 0
%       for each byte b of StreamKey
%           H = mod(H*31 + b, 2^32)
%       end
%       SubSeed = mod(H + AxisIndex*104729 + BaseSeed, 2^32)
%
%   Properties (documented, verified in the Phase B statistical harness):
%       - Deterministic:  same inputs -> same SubSeed (bit-exact).
%       - Reproducible:   a fixed Config.RandomSeed reproduces the whole
%                         realization exactly (B3).
%       - Channel/axis separation: different (StreamKey, AxisIndex) yield
%                         different sub-seeds with high probability; the
%                         Phase B harness empirically confirms near-zero
%                         cross-correlation between channels (B4).
%
%   Inputs:
%       BaseSeed   : nonnegative integer scalar (Config.RandomSeed).
%       StreamKey  : char/string label naming the channel (e.g. 'IMU.Accel').
%       AxisIndex  : positive integer axis index (1..K) within the channel.
%
%   Output:
%       SubSeed    : integer in [0, 2^32-1] for RandStream('mt19937ar',...).

    %% Input Validation

    if nargin ~= 3
        error( ...
            'ASRTE:DeriveStreamSeed:InvalidInputCount', ...
            'DeriveStreamSeed requires BaseSeed, StreamKey, AxisIndex.');
    end

    if ~(isnumeric(BaseSeed) && isreal(BaseSeed) && isscalar(BaseSeed) && ...
            isfinite(BaseSeed) && BaseSeed >= 0 && BaseSeed == floor(BaseSeed))
        error( ...
            'ASRTE:DeriveStreamSeed:InvalidBaseSeed', ...
            'BaseSeed must be a nonnegative integer scalar.');
    end

    if ~(ischar(StreamKey) || isstring(StreamKey)) || strlength(string(StreamKey)) < 1
        error( ...
            'ASRTE:DeriveStreamSeed:InvalidStreamKey', ...
            'StreamKey must be a nonempty char or string.');
    end

    if ~(isnumeric(AxisIndex) && isreal(AxisIndex) && isscalar(AxisIndex) && ...
            isfinite(AxisIndex) && AxisIndex >= 1 && AxisIndex == floor(AxisIndex))
        error( ...
            'ASRTE:DeriveStreamSeed:InvalidAxisIndex', ...
            'AxisIndex must be a positive integer scalar.');
    end

    %% Exact integer polynomial hash of the stream key (mod 2^32)

    Modulus = 2^32;
    KeyBytes = double(char(StreamKey));

    Hash = 0;
    for ByteIndex = 1:numel(KeyBytes)
        Hash = mod(Hash * 31 + KeyBytes(ByteIndex), Modulus);
    end

    %% Mix axis index and base seed (all terms exact in double)

    SubSeed = mod( ...
        Hash + ...
        double(AxisIndex) * 104729 + ...
        double(BaseSeed), ...
        Modulus);

end

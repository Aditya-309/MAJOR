function Report = ValidateNoiseStatistics()
%VALIDATENOISESTATISTICS Phase B6 statistical validation of Block 5 noise.
%
%   Report = ValidateNoiseStatistics()
%
%   Validates the corrected per-(channel,axis) independent random streams:
%
%       B1/B4 : cross-correlation between every pair of channels/axes is
%               near zero (no channel replays another's sequence).
%       B2/B3 : identical Config.RandomSeed reproduces the realization
%               exactly (bit-identical); a different seed differs.
%       B5    : noise distributions preserved (mean ~ 0, std ~ configured
%               sigma) - the public interfaces and distributions are
%               unchanged; only the stream separation changed.
%       B6    : mean, standard deviation, autocorrelation, cross-correlation
%               and reproducibility are measured, not assumed.
%
%   Uses the real noisemodels.GenerateSensorNoise orchestration.

    ProjectRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(ProjectRoot);

    %% Fixed evaluation timeline (uniform, dt = 0.01 s)
    dt = 0.01;
    N = 10000;
    Time_s = (0:N-1).' * dt;

    SensorTimeline = struct();
    SensorTimeline.GNSS.Time_s = Time_s;
    SensorTimeline.IMU.Time_s = Time_s;
    SensorTimeline.AirData.Time_s = Time_s;
    SensorTimeline.Magnetometer.Time_s = Time_s;

    Config = noisemodels.SensorNoiseConfig();

    %% Reproducibility (B3): same seed -> identical, different seed -> differs
    NoiseA = noisemodels.GenerateSensorNoise(SensorTimeline, Config);
    NoiseB = noisemodels.GenerateSensorNoise(SensorTimeline, Config);
    ConfigDiff = noisemodels.SensorNoiseConfig('RandomSeed', Config.RandomSeed + 1);
    NoiseC = noisemodels.GenerateSensorNoise(SensorTimeline, ConfigDiff);

    SeriesA = localCollect(NoiseA);
    SeriesB = localCollect(NoiseB);
    SeriesC = localCollect(NoiseC);

    Keys = fieldnames(SeriesA);
    ReproSame = true;
    ReproDiff = false;
    for k = 1:numel(Keys)
        ReproSame = ReproSame && isequal(SeriesA.(Keys{k}), SeriesB.(Keys{k}));
        ReproDiff = ReproDiff || ~isequal(SeriesA.(Keys{k}), SeriesC.(Keys{k}));
    end

    %% Expected per-axis standard deviations
    GyroARW = Config.IMU.GyroARW_radpsSqrtHz;
    AccelVRW = Config.IMU.AccelVRW_mps2SqrtHz;
    Expected = struct();
    Expected.GNSS_Pos_N = Config.GNSS.HorizontalNoiseSigma_m;
    Expected.GNSS_Pos_E = Config.GNSS.HorizontalNoiseSigma_m;
    Expected.GNSS_Pos_D = Config.GNSS.VerticalNoiseSigma_m;
    Expected.GNSS_Vel_N = Config.GNSS.VelocityNoiseSigma_mps;
    Expected.GNSS_Vel_E = Config.GNSS.VelocityNoiseSigma_mps;
    Expected.GNSS_Vel_D = Config.GNSS.VelocityNoiseSigma_mps;
    Expected.Airspeed = Config.Airspeed.NoiseSigma_mps;
    Expected.Mag_X = Config.Magnetometer.NoiseSigma_uT;
    Expected.Mag_Y = Config.Magnetometer.NoiseSigma_uT;
    Expected.Mag_Z = Config.Magnetometer.NoiseSigma_uT;
    Expected.IMU_Accel_X = AccelVRW / sqrt(dt);
    Expected.IMU_Accel_Y = AccelVRW / sqrt(dt);
    Expected.IMU_Accel_Z = AccelVRW / sqrt(dt);
    Expected.IMU_Gyro_X = GyroARW / sqrt(dt);
    Expected.IMU_Gyro_Y = GyroARW / sqrt(dt);
    Expected.IMU_Gyro_Z = GyroARW / sqrt(dt);

    %% Per-series mean, std, autocorrelation (B6)
    Tol = 3 / sqrt(N);   % ~3-sigma sampling tolerance for a unit-variance series

    fprintf('\n=== Per-channel statistics (N=%d, dt=%.3f) ===\n', N, dt);
    fprintf('%-14s %10s %10s %10s %12s %10s\n', ...
        'series', 'mean', 'std', 'expStd', 'max|acf(k>0)|', 'verdict');

    StatPass = true;
    for k = 1:numel(Keys)
        Key = Keys{k};
        x = SeriesA.(Key);
        x = x(:);
        m = mean(x);
        s = std(x);
        es = Expected.(Key);
        xc = x - m;
        denom = sum(xc.^2);
        % autocorrelation up to lag 20
        maxacf = 0;
        for lag = 1:20
            ac = sum(xc(1+lag:end).*xc(1:end-lag)) / denom;
            maxacf = max(maxacf, abs(ac));
        end
        ok = (abs(m) < Tol*es) && (abs(s-es)/es < 0.10) && (maxacf < 5*Tol);
        StatPass = StatPass && ok;
        if ok, v='PASS'; else, v='FAIL'; end
        fprintf('%-14s %10.4f %10.4f %10.4f %12.4f %10s\n', ...
            Key, m, s, es, maxacf, v);
    end

    %% Cross-correlation between every pair of series (B4)
    fprintf('\n=== Cross-correlation (off-diagonal must be ~0) ===\n');
    NumKeys = numel(Keys);
    MaxOffDiag = 0;
    WorstPair = '';
    for i = 1:NumKeys
        xi = SeriesA.(Keys{i}); xi = xi(:) - mean(xi(:));
        for j = i+1:NumKeys
            xj = SeriesA.(Keys{j}); xj = xj(:) - mean(xj(:));
            cc = (xi.' * xj) / (sqrt(sum(xi.^2))*sqrt(sum(xj.^2)));
            if abs(cc) > MaxOffDiag
                MaxOffDiag = abs(cc);
                WorstPair = sprintf('%s~%s', Keys{i}, Keys{j});
            end
        end
    end
    CrossPass = MaxOffDiag < 5*Tol;
    fprintf('max |zero-lag cross-corr| = %.4f  (tol %.4f) at %s : %s\n', ...
        MaxOffDiag, 5*Tol, WorstPair, localTF(CrossPass));

    %% Summary
    fprintf('\n=== Phase B6 summary ===\n');
    fprintf('Reproducibility (same seed identical)  : %s\n', localTF(ReproSame));
    fprintf('Seed sensitivity (diff seed differs)   : %s\n', localTF(ReproDiff));
    fprintf('Per-channel mean/std/autocorr          : %s\n', localTF(StatPass));
    fprintf('Cross-channel independence (B4)        : %s\n', localTF(CrossPass));

    Report = struct();
    Report.ReproSame = ReproSame;
    Report.ReproDiff = ReproDiff;
    Report.StatPass = StatPass;
    Report.CrossPass = CrossPass;
    Report.MaxOffDiag = MaxOffDiag;
    Report.AllPass = ReproSame && ReproDiff && StatPass && CrossPass;

end

function Series = localCollect(Noise)
%LOCALCOLLECT Flatten the white-noise channels into named series.

    Series = struct();
    G = Noise.GNSS.MeasurementNoise;
    Series.GNSS_Pos_N = G.PositionNoise_m(:, 1);
    Series.GNSS_Pos_E = G.PositionNoise_m(:, 2);
    Series.GNSS_Pos_D = G.PositionNoise_m(:, 3);
    Series.GNSS_Vel_N = G.VelocityNoise_mps(:, 1);
    Series.GNSS_Vel_E = G.VelocityNoise_mps(:, 2);
    Series.GNSS_Vel_D = G.VelocityNoise_mps(:, 3);
    I = Noise.IMU.MeasurementNoise;
    Series.IMU_Accel_X = I.AccelerometerNoise_mps2(:, 1);
    Series.IMU_Accel_Y = I.AccelerometerNoise_mps2(:, 2);
    Series.IMU_Accel_Z = I.AccelerometerNoise_mps2(:, 3);
    Series.IMU_Gyro_X = I.GyroscopeNoise_radps(:, 1);
    Series.IMU_Gyro_Y = I.GyroscopeNoise_radps(:, 2);
    Series.IMU_Gyro_Z = I.GyroscopeNoise_radps(:, 3);
    Series.Airspeed = Noise.Airspeed.AirspeedNoise_mps;
    M = Noise.Magnetometer.MagnetometerNoise_uT;
    Series.Mag_X = M(:, 1);
    Series.Mag_Y = M(:, 2);
    Series.Mag_Z = M(:, 3);
end

function s = localTF(flag)
%LOCALTf Convert logical to 'PASS'/'FAIL' char.

    if flag
        s = 'PASS';
    else
        s = 'FAIL';
    end

end

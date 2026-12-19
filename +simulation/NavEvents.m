function C = NavEvents(events,t,selector,seed,selection,corruption)
%NAVEVENTS Translate SI window events to validated Block 11 requests.
% Loss events are binary (Value unused). Intermittent Value is a dropout
% probability. Scalar additive offsets apply equally to the three axes.
if nargin<6,corruption=[];end
assert(isstruct(events) && (isempty(events) || (isrow(events) && ...
    all(isfield(events,{'Kind','Start','Duration','Value','Shape'})))), ...
    'Simulation:Navigate:Events','Expected a sensor-event row vector.');
C = resilience.ResilienceConfig();
C.Source.Mode = 'Generate';
C.Source.ScenarioSelector = selector;
C.Source.NoiseSeed = seed;
if strcmp(selection,'Both')
    C.Estimators = {'EKF','UKF'};
else
    C.Estimators = {selection};
end
for k = 1:numel(events)
    e = events(k);
    validateattributes(e.Start,{'double'},{'real','finite','scalar','>=',t(1)});
    validateattributes(e.Duration,{'double'},{'real','finite','scalar','positive'});
    validateattributes(e.Value,{'double'},{'real','finite','scalar'});
    assert(ischar(e.Shape) && strcmp(e.Shape,'window') && ...
        ischar(e.Kind) && isrow(e.Kind) && isfinite(e.Start+e.Duration), ...
        'Simulation:Navigate:Window','Expected a finite sensor window.');
    switch e.Kind
        case 'GNSSLoss'
            kind = 'GNSSCompleteLoss';
            params = struct();
        case 'GNSSIntermittent'
            kind = 'GNSSIntermittent';
            params = struct('Mode','SeededDropout','DropProbability',e.Value);
        case {'GNSSPositionLoss','GNSSVelocityLoss'}
            kind = 'GNSSPartialLoss';
            params = struct('DeniedChannels',e.Kind(5:end-4));
        case 'GNSSCorruption'
            kind = 'GNSSCorruption';
            params = struct('Kind','ConstantBias','Channels','Position', ...
                'Magnitude',e.Value); % m, NED
        case 'IMU'
            kind = 'IMUDegradation';
            params = struct('Kind','Offset','Target','Accelerometer', ...
                'Magnitude',e.Value); % m/s^2, body
        case 'Magnetometer'
            kind = 'MagnetometerDegradation';
            params = struct('Kind','Bias','Magnitude',e.Value); % T, body
        otherwise
            error('Simulation:Navigate:Kind','Unsupported sensor event: %s.',e.Kind);
    end
    C.Events(k) = struct('Label',sprintf('%s_%d',e.Kind,k),'Type',kind, ...
        'Start_s',e.Start,'End_s',e.Start+e.Duration,'Preset','','Params',params);
end
bounds = struct('StartTime_s',t(1),'EndTime_s',t(end));
check = resilience.ValidateExperimentConfig(C,bounds);
assert(check.Passed,'Simulation:Navigate:Events','%s',strjoin(check.Issues,'; '));
if ~isempty(corruption)
    % Provenance of the effective Block 8 measurement corruption. Set after
    % frozen validation; the severity values are Block 8 percentages.
    C.Source.Corruption = corruption;
end
end

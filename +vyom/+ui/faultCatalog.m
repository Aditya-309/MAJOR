function list = faultCatalog(presets)
%FAULTCATALOG Typed templates; never infer units from an edited number.
list = struct('Name',{},'Tip',{},'Type',{},'Preset',{},'Params',{}, ...
    'First',{},'Second',{},'Default',{});
add('GNSS: complete loss','Remove all satellite fixes, not the inertial readings.', ...
    'GNSSCompleteLoss',struct(),'','','');
add('GNSS: periodic loss','Repeat unavailable then available intervals, starting off.', ...
    'GNSSIntermittent',struct('Mode','Periodic'),'Off (s)','On (s)','');
add('GNSS: random dropout','Independently drop each fix with the specified probability (0 to 1).', ...
    'GNSSIntermittent',struct('Mode','SeededDropout'),'Probability','','');
for group = {'Position','Velocity'}
    add(['GNSS: lose ' lower(group{1})],['Remove only ' lower(group{1}) '; the other group can still be used.'], ...
        'GNSSPartialLoss',struct('DeniedChannels',group{1}),'','','');
end
add('Magnetometer: loss','Remove magnetic aiding, leaving other measurements unchanged.', ...
    'MagnetometerDegradation',struct('Kind','AvailabilityLoss'),'','','');
for p = reshape(presets,1,[])
    q = struct('Kind',p.Kind,'Magnitude',p.Magnitude);
    if strcmp(p.AppliesTo,'GNSSCorruption')
        q.Channels = 'Position';
        if contains(p.Name,'Velocity'), q.Channels = 'Velocity'; end
    elseif strcmp(p.AppliesTo,'IMUDegradation')
        q.Target = 'Accelerometer';
        if contains(p.Name,'Gyro'), q.Target = 'Gyroscope'; end
    end
    tip = sprintf('%s %s %s. Factor 1 uses the sensor model; 2 doubles this fault.', ...
        p.Semantics,mat2str(p.Magnitude,6),p.Unit);
    add(['Preset: ' p.Name],tip,p.AppliesTo,q,'Factor (x)','','1');
    list(end).Preset = p.Name;
end
channels = {'Position','Velocity','Both'};
units = {'m','m/s','m; m/s'};
targets = {'Accelerometer','Gyroscope','Both'};
imuUnits = {'m/s^2','rad/s','m/s^2; rad/s'};
for k = 1:3
    for kind = {'ConstantBias','Ramp','NoiseIncrease','Outlier'}
        period = '';
        if strcmp(kind{1},'Outlier'), period = 'Period (s)'; end
        add(['GNSS ' channels{k} ': ' kind{1}], ...
            [meaning(kind{1}) ' North, east, down in ' units{k} '.'], ...
            'GNSSCorruption',struct('Channels',channels{k},'Kind',kind{1}), ...
            ['N E D (' units{k} ')'],period,'');
    end
    for kind = {'Noise','Offset','Drift','ScaleFactor'}
        unit = imuUnits{k};
        if strcmp(kind{1},'ScaleFactor'), unit = 'fraction'; end
        add(['IMU ' targets{k} ': ' kind{1}], ...
            [meaning(kind{1}) ' Body X, Y, Z in ' unit '.'], ...
            'IMUDegradation',struct('Target',targets{k},'Kind',kind{1}), ...
            ['X Y Z (' unit ')'],'','');
    end
end
for kind = {'Noise','Bias','TransientDisturbance'}
    duration = '';
    if strcmp(kind{1},'TransientDisturbance'), duration = 'Duration (s)'; end
    add(['Magnetometer: ' kind{1}],[meaning(kind{1}) ' Body X, Y, Z in tesla.'], ...
        'MagnetometerDegradation',struct('Kind',kind{1}),'X Y Z (T)',duration,'');
end
    function add(name,tip,type,params,first,second,initial)
        list(end+1) = struct('Name',name,'Tip',tip,'Type',type,'Preset','', ...
            'Params',params,'First',first,'Second',second,'Default',initial);
    end
end

function text = meaning(kind)
switch kind
    case {'Noise','NoiseIncrease'}, text = 'Add random noise with this standard deviation.';
    case {'Ramp','Drift'}, text = 'Ramp from zero to this final offset.';
    case 'Outlier', text = 'Add spikes at sample times matching this period.';
    case 'ScaleFactor', text = 'Multiply by 1 plus the fraction (0.01 adds 1%).';
    case 'TransientDisturbance', text = 'Add an offset for the initial duration only.';
    otherwise, text = 'Add a constant offset.';
end
end

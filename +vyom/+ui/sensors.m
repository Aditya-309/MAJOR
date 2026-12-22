function D = sensors(root,S,choice)
%SENSORS Compare recorded native-rate streams; never resample across an outage.
if nargin==0, cached(); D = []; return; end
keys = {'GNSS','IMU','Magnetometer','AirData'};
menu = {
    'Four-sensor overview','samples','Cumulative available samples. A plateau means no new available rows, not necessarily a fault. Observed rate = recorded intervals / elapsed seconds.';
    'Availability','available (0/1)','One means the realistic sensor reported available, not that a measurement was accepted.';
    'Sample spacing','ms','Elapsed milliseconds since the previous realistic sample. A long interval may indicate missing rows.';
    'Preprocessed data quality','valid (0/1)','One means the native measurement passed preprocessing checks. This is not filter acceptance.';
    'Preprocessed outlier flags','flag (0/1)','One marks a physical or statistical outlier on any channel. A flag alone does not prove a fault.'};
% Display label, stream index, MAT field, column, native PP field, unit, scale.
ch = {
    'GNSS altitude',1,'Altitude_m',1,'Altitude_m','m',1;
    'GNSS latitude',1,'Latitude_rad',1,'Latitude_rad','deg',180/pi;
    'GNSS longitude',1,'Longitude_rad',1,'Longitude_rad','deg',180/pi;
    'Air data TAS',4,'TrueAirspeed_mps',1,'TrueAirspeed_mps','m/s',1;
    'Air data dynamic pressure',4,'DynamicPressure_Pa',1,'DynamicPressure_Pa','Pa',1};
body = 'XYZ'; ned = {'North','East','Down'};
ch = [ch;cell(12,7)];
for k = 1:3
    j = 5+4*(k-1);
    ch(j+1,:) = {['GNSS velocity ' ned{k}],1,'Velocity_NED_mps',k,['Velocity_' ned{k} '_mps'],'m/s',1};
    ch(j+2,:) = {['IMU acceleration ' body(k)],2,'Accelerometer_mps2',k,['Accelerometer_' body(k) '_mps2'],'m/s^2',1};
    ch(j+3,:) = {['IMU gyro ' body(k)],2,'Gyroscope_radps',k,['Gyroscope_' body(k) '_radps'],'rad/s',1};
    ch(j+4,:) = {['Magnetometer ' body(k)],3,'MagneticFieldBody_uT',k,['MagneticFieldBody_' body(k) '_T'],'uT',1};
end
n = size(menu,1);
menu = [menu;cell(2*size(ch,1),3)];
notes = {'GNSS uses geographic angles and north/east/down velocity.', ...
    'Body X forward, Y right, Z down. Accelerometers measure specific force.', ...
    'Body magnetic field; preprocessed tesla converted to microtesla.', ...
    'Air data is diagnostic only, not fused. TAS means true airspeed.'};
for k = 1:size(ch,1)
    unit = ch{k,6}; label = ch{k,1};
    menu(n+k,:) = {label,unit,[label ' (' unit '). ' notes{ch{k,2}} ...
        ' Ideal is a model, realistic includes corruption and preprocessing does not guarantee noise removal.']};
end
for k = 1:size(ch,1)
    menu(n+size(ch,1)+k,:) = {['Noise / corruption: ' ch{k,1}],ch{k,6}, ...
        ['Realistic minus ideal ' ch{k,1} ' (' ch{k,6} ') at matching timestamps. Includes bias and other effects, not just random noise.']};
end
if isempty(choice)
    D.Options = menu(:,1).'; D.Help = menu(:,3).'; return
end
D = struct('Title',choice,'Unit','','Note','Unknown sensor metric.','Series',[]);
i = find(strcmp(choice,menu(:,1)),1);
if isempty(i), return; end
D.Unit = menu{i,2}; D.Note = menu{i,3};
try
    [folder,M] = registered(root,S.Run);
    truth = vyom.ui.telemetry(root,S,'Altitude');
    span = [];
    if ~isempty(truth.Series)
        span = truth.Series(1).X([1 end]);
        if isfield(truth,'BreakTime')
            D.BreakTime = truth.BreakTime;
            D.Events = D.BreakTime; D.Labels = {'Verified simulator trim reset'};
            D.Note = sprintf('%s Verified trim reset at %.6g s.',D.Note,D.BreakTime);
        end
    else
        D.Note = [D.Note ' Truth unavailable; trim not verified.'];
    end
    realistic = raw(folder,'RealisticSensorTelemetry','RealisticSensorTelemetry',M,keys);
    P = struct();
    if i>=4 && i<=n+size(ch,1)
        if ~isempty(S.PP)
            pp = revision(root,S);
            a = cached(checked(fullfile(pp,'PreprocessedData.mat')),'PreprocessedData');
            verifyPP(a.RunInfo,S);
            P = a.NativeRate;
        else
            D.Note = [D.Note ' No preprocessing revision selected.'];
        end
    end
    severity = {'GNSS_percent','IMU_percent','Magnetometer_percent','Airspeed_percent'};
    levels = M.GenerationConfig.Corruption;
    if i<=n
        for k = 1:4
            name = keys{k};
            if i<=3
                if ~isfield(realistic,name), continue; end
                v = realistic.(name); t = v.Time_s(:); ok = v.Available(:)==1;
                switch i
                    case 1, y = cumsum(ok);
                    case 2, y = ok;
                    case 3, y = [NaN;diff(t)*1000];
                end
                D = summaryFor(D,M,span,name,t,ok,levels.(severity{k}));
            else
                if ~isfield(P,name) || ~isfield(P.(name),'MeasurementValid'), continue; end
                v = P.(name); t = v.Time_s(:); y = v.MeasurementValid(:);
                if i==5, y = v.Flags.PhysicalOutlier(:) | v.Flags.StatisticalOutlier(:); end
                D.Note = sprintf('%s %s: %d/%d set.',D.Note,name,nnz(y),numel(t));
            end
            D = linesFor(D,t,y,{name});
        end
    else
        ideal = raw(folder,'IdealSensorTelemetry','IdealSensorTelemetryToSave',M,keys);
        row = ch(mod(i-n-1,size(ch,1))+1,:); k = row{2}; name = keys{k};
        if isfield(realistic,name)
            v = realistic.(name);
            D = summaryFor(D,M,span,name,v.Time_s(:),v.Available(:)==1,levels.(severity{k}));
        end
        if k==2 && strcmp(row{3},'Accelerometer_mps2') && isfield(D,'BreakTime')
            D.Note = [D.Note ' The ideal model differentiates body velocity. A reset can produce spikes on either side of trim, before any sensor noise is added.'];
        end
        [ti,yi] = channel(ideal,name,row);
        [tr,yr] = channel(realistic,name,row);
        if i>n+size(ch,1)
            [~,ir,ii] = intersect(tr,ti,'stable');
            residual = nan(size(tr)); residual(ir) = yr(ir)-yi(ii);
            D = linesFor(D,tr,residual,{'Realistic - ideal'});
            if ~isempty(D.Series)
                D.Note = sprintf('%s %d finite pairs; mean %.4g, standard deviation %.4g %s.', ...
                    D.Note,nnz(isfinite(residual)),mean(residual,'omitnan'),std(residual,'omitnan'),D.Unit);
            end
        else
            D = linesFor(D,ti,yi,{'Ideal'}); D = linesFor(D,tr,yr,{'Realistic'});
            if isfield(P,name) && isfield(P.(name),row{5})
                v = P.(name); y = v.(row{5})(:)*row{7};
                if k==3, y = y*1e6; end
                y(v.MeasurementValid(:)~=1) = NaN;
                D = linesFor(D,v.Time_s,y,{'Preprocessed'});
                D.Note = [D.Note ' Only valid preprocessed samples shown.'];
            end
        end
    end
    if isempty(D.Series), D.Note = ['No usable saved samples. ' D.Note]; end
catch err
    D.Series = []; D.Note = ['Sensor data unavailable: ' err.message];
end
end

function D = summaryFor(D,M,span,name,t,ok,setting)
rate = NaN; expected = NaN; observed = NaN; pct = NaN;
key = [name '_SampleRate_Hz'];
if isfield(M.GenerationConfig,'Timing') && isfield(M.GenerationConfig.Timing,key)
    rate = M.GenerationConfig.Timing.(key);
    if ~isempty(span) && isscalar(rate) && isfinite(rate) && rate>0
        % Native timelines include the exact flight endpoint, even off-grid.
        timeline = sensormodels.BuildSensorTimeline(struct('Time_s',span),rate);
        expected = timeline.SampleCount;
    end
end
if ~isfield(D,'Summary')
    D.Note = [D.Note ' Counts include the final sample, which can shorten the last interval.'];
end
if numel(t)>1 && all(diff(t)>0), observed = (numel(t)-1)/(t(end)-t(1)); end
if ~isempty(t), pct = 100*nnz(ok)/numel(t); end
D.Summary.(name) = struct('NominalHz',rate,'ObservedHz',observed, ...
    'NominalCount',expected,'RecordedCount',numel(t),'AvailableCount',nnz(ok),'AvailablePercent',pct);
D.Note = sprintf(['%s\n%s: nominal %s Hz / %s rows; observed %s Hz / %d rows; ' ...
    '%d available (%s%%); corruption setting %g%%.'],D.Note,name,number(rate), ...
    number(expected),number(observed),numel(t),nnz(ok),number(pct),setting);
end

function label = number(value)
label = 'n/a';
if isscalar(value) && isfinite(value), label = sprintf('%.7g',value); end
end

function v = cached(f,var)
% One slot per known source (ideal, realistic, native PP), not per run or view.
% Caller rechecks registration, canonical path and provenance on every use.
persistent slots
if nargin==0, slots = struct(); return; end
file = java.io.File(f);
key = {f,file.length(),file.lastModified()};
if isfield(slots,var) && isequal(slots.(var).Key,key)
    v = slots.(var).Value; return
end
a = load(f,var); v = a.(var);
assert(isequal(key,{f,file.length(),file.lastModified()}),'Sensor source changed while loading.');
if strcmp(var,'PreprocessedData')
    v = struct('RunInfo',v.RunInfo,'NativeRate',v.NativeRate);
end
slots.(var) = struct('Key',{key},'Value',v);
end

function v = raw(folder,sub,var,M,keys)
f = fullfile(folder,sub,[sub '.mat']); v = struct();
if ~isfile(f), return; end
v = cached(checked(f),var);
for k = 1:numel(keys)
    key = keys{k};
    if isfield(v,key)
        assert(numel(v.(key).Time_s)==M.Telemetry.([key 'SampleCount']),'Sensor count mismatch.');
    end
end
end

function [t,y] = channel(raw,name,row)
t = zeros(0,1); y = t;
if ~isfield(raw,name) || ~isfield(raw.(name),row{3}), return; end
v = raw.(name); t = v.Time_s(:); values = v.(row{3});
if isvector(values) && numel(values)==numel(t), values = values(:); end
y = values(:,row{4})*row{7}; y(v.Available(:)~=1) = NaN;
end

function folder = revision(root,S)
assert(~isempty(regexp(S.PP,['^' S.Run '__PP_\d{8}_\d{6}_\d{2}$'],'once')), ...
    'Select a preprocessing revision belonging to this run.');
folder = fullfile(root,'production','Preprocessed',S.Run,S.PP);
assert(~isfile(fullfile(folder,'ProcessingFailed.txt')),'Preprocessing failed.');
report = jsondecode(fileread(checked(fullfile(folder,'PreprocessingReport.json'))));
verifyPP(report.RunInfo,S);
end

function verifyPP(info,S)
assert(strcmp(info.RunID,S.Run) && strcmp(info.PreprocessID,S.PP) && ...
    strcmp(info.Status,'SUCCESS'),'Source run or preprocessing revision mismatch.');
end

function [folder,M] = registered(root,id)
assert(~isempty(regexp(id,'^Run_[0-9]+_[0-9]{8}_[0-9]{6}$','once')), ...
    'Select a registered run.');
p = fullfile(root,'production');
R = jsondecode(fileread(checked(fullfile(p,'RunRegistry.json'))));
row = R.Runs(strcmp({R.Runs.RunID},id));
assert(isscalar(row) && strcmp(row.Status,'REGISTERED'),'Run is not uniquely registered.');
folder = fullfile(p,'Runs',id);
M = jsondecode(fileread(checked(fullfile(folder,'RunMetadata.json'))));
assert(strcmp(M.Run.RunID,id) && strcmp(M.Validation.Status,'PASSED') && ...
    isequal(row.ScenarioID,M.Scenario.ID),'Run metadata or validation mismatch.');
end

function path = checked(path)
% Never follow a historical absolute path in a saved record.
assert(isfile(path) && strcmpi(char(java.io.File(path).getCanonicalPath()),path), ...
    'Saved source is missing or outside its expected location.');
end

function D = linesFor(D,t,y,names)
t = double(t(:));
assert(size(y,1)==numel(t) && size(y,2)==numel(names),'Inconsistent sample dimensions.');
for k = 1:numel(names)
    v = double(y(:,k));
    if any(isfinite(t) & isfinite(v))
        D.Series = [D.Series struct('Name',names{k},'X',t,'Y',v,'Z',[])];
    end
end
end

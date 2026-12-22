function D = telemetry(root,S,choice)
%TELEMETRY Read-only simulator truth and saved schedules for a registered run.
if nargin==0,truth();D=[];return;end
menu = {
    '3D trajectory','m','East, north and up in metres from the first fix. A break marks a verified simulator trim reset, not a flight segment.';
    'Altitude','m','Height above sea level in metres, not clearance above terrain.';
    'Position NED','m','North, east and down in metres from the first truth sample. Down increases during descent.';
    'Velocity NED','m/s','Ground-relative velocity in metres per second. Positive down means descending.';
    'Attitude','deg','Roll is bank, pitch is nose angle and yaw is heading in degrees. Wrapping can cause jumps.';
    'True airspeed (TAS)','m/s','Speed through the air in m/s from the ideal air-data model, not indicated or ground speed.';
    'Ground speed','m/s','Horizontal speed over the ground in m/s. This excludes vertical motion.';
    'Wind schedule','m/s','Commanded north, east and down wind in m/s, not a measured wind. An absent table is not evidence of calm.';
    'Control schedules','normalized','Recorded pilot commands, not surface angles. Signed controls range from -1 to 1; throttle from 0 to 1.';
    'Scenario events','active (0/1)','One marks a declared event window in simulation seconds. A request does not prove the effect occurred.';
    'Sensor availability','available (0/1)','One means the realistic sensor reports available at that instant, not that the filter accepted it.';
    'Sensor sample counts','samples','Cumulative recorded samples, including unavailable rows. Faster sensors accumulate more samples.'};
if isempty(choice)
    D.Options = menu(:,1).'; D.Help = menu(:,3).'; return
end
D = struct('Title',choice,'Unit','','Note','Unknown telemetry metric.','Series',[], ...
    'Events',[],'Labels',{{}});
i = find(strcmp(choice,menu(:,1)),1);
if isempty(i), return; end
D.Unit = menu{i,2}; D.Note = menu{i,3};
try
    [folder,M] = registered(root,S.Run);
    [G,T,trim] = truth(folder,M);
    t = T.Time_s;
    windows = M.GenerationConfig.Scenario.DeclaredEvents;
    for field = fieldnames(windows).'
        key = field{1}; event = windows.(key);
        if ~event.Enabled, continue; end
        w = [event.StartTime_s event.EndTime_s];
        if numel(w)~=2 || w(2)<t(1) || w(1)>t(end), continue; end
        labels = {[key ' start'],[key ' end']};
        keep = isfinite(w) & w>=t(1) & w<=t(end);
        D.Events = [D.Events w(keep)]; D.Labels = [D.Labels labels(keep)];
        if i==10, D = linesFor(D,t,t>=w(1) & t<=w(2),{key}); end
    end
    if trim.Verified
        D.Events(end+1) = trim.Time_s; D.Labels{end+1} = 'Trim reset';
    end
    [D.Events,order] = sort(D.Events); D.Labels = D.Labels(order);
    ned = {'North','East','Down'};
    if ismember(i,[1 6])
        A = stream(folder,'IdealSensorTelemetry','IdealSensorTelemetryToSave');
    end
    if ismember(i,[1 11 12])
        R = stream(folder,'RealisticSensorTelemetry','RealisticSensorTelemetry');
        counts = {};
        for field = {'GNSS','IMU','Magnetometer','AirData'}
            key = field{1};
            if ~isfield(R,key), counts{end+1} = [key ' unavailable']; continue; end %#ok<AGROW>
            v = R.(key); n = numel(v.Time_s);
            assert(n==M.Telemetry.([key 'SampleCount']),'Sensor count mismatch.');
            counts{end+1} = sprintf('%s %d/%d',key,nnz(v.Available==1),n); %#ok<AGROW>
            if i==11, D = linesFor(D,v.Time_s,v.Available(:),{key}); end
            if i==12, D = linesFor(D,v.Time_s,(1:n).',{key}); end
        end
        D.Note = [D.Note ' Available/recorded: ' strjoin(counts,', ') '.'];
    end
    switch i
        case 1
            P = T.P;
            if trim.Verified
                cut = find(t==trim.Time_s,1);
                P = [P(1:cut-1,:); nan(1,3); P(cut:end,:)];
            end
            D.Series = struct('Name','Truth','X',P(:,2),'Y',P(:,1),'Z',-P(:,3));
            status = 'End of record';
            if G.Termination.Occurred, status = ['Terminated: ' char(G.Termination.Reason)]; end
            tas = 'unavailable';
            if isfield(A,'AirData')
                a = A.AirData;
                k = find(a.Available(:)==1 & isfinite(a.TrueAirspeed_mps(:)) & a.Time_s(:)<=t(end),1,'last');
                if ~isempty(k), tas = sprintf('%.2f m/s at %.3f s',a.TrueAirspeed_mps(k),a.Time_s(k)); end
            end
            D.Note = sprintf(['%s | %s, %.3f s | Alt %.1f m, TAS %s, ground %.2f m/s, ' ...
                'climb %+.2f m/s, roll %.1f, pitch %.1f, heading %.1f deg. %s'], ...
                M.Scenario.Name,status,t(end),G.Position.Altitude_m(end),tas, ...
                hypot(T.V(end,1),T.V(end,2)),-T.V(end,3),rad2deg(T.Euler(end,:)),D.Note);
            D.Flight=struct('Time',t,'Altitude',G.Position.Altitude_m(:),'Velocity',T.V,'Euler',rad2deg(T.Euler),'Position',T.P);
            for sensor={'GNSS','IMU','AirData','Magnetometer'}
                key=sensor{1};
                if isfield(R,key),D.Flight.(key)=struct('Time',R.(key).Time_s(:),'OK',R.(key).Available(:));end
            end
            if isfield(A,'AirData') && isfield(A.AirData,'TrueAirspeed_mps'),D.Flight.TAS=struct('Time',A.AirData.Time_s(:),'Value',A.AirData.TrueAirspeed_mps(:),'OK',A.AirData.Available(:));end
            D.Events = []; D.Labels = {};
        case 2
            D = linesFor(D,t,G.Position.Altitude_m(:),{'Altitude'});
        case 3
            D = linesFor(D,t,T.P,ned);
        case 4
            D = linesFor(D,t,T.V,ned);
        case 5
            D = linesFor(D,t,rad2deg(T.Euler),{'Roll','Pitch','Yaw'});
        case 6
            if isfield(A,'AirData')
                a = A.AirData; y = a.TrueAirspeed_mps(:); y(a.Available~=1) = NaN;
                D = linesFor(D,a.Time_s,y,{'Ideal TAS'});
            end
        case 7
            D = linesFor(D,t,hypot(T.V(:,1),T.V(:,2)),{'Ground speed'});
        case 8
            xml = fileread(checked(fullfile(folder,'Block7','Script.xml')));
            for k = 1:3
                pat = ['<set name="atmosphere/wind-' lower(ned{k}) '-fps">\s*<function>\s*' ...
                    '<table>\s*<independentVar>[^<]*</independentVar>\s*<tableData>([^<]*)</tableData>'];
                token = regexp(xml,pat,'tokens','once');
                if isempty(token), continue; end
                pairs = sscanf(token{1},'%f',[2 Inf]).';
                rows = pairs(:,1)>=t(1) & pairs(:,1)<=t(end);
                D = linesFor(D,pairs(rows,1),pairs(rows,2)*0.3048,ned(k));
            end
        case 9
            C = readtable(checked(fullfile(folder,'Block7','Telemetry.csv')), ...
                'VariableNamingRule','preserve');
            names = C.Properties.VariableNames;
            clock = C{:,endsWith(names,'/simulation/sim-time-sec')};
            rows = clock>=t(1) & clock<=t(end);
            for key = {'Elevator','Aileron','Rudder','Throttle'}
                col = endsWith(names,['/fcs/' lower(key{1}) '-cmd-norm']);
                if any(col), D = linesFor(D,clock(rows),C{rows,col},key); end
            end
    end
    if isempty(D.Series), D.Note = ['No matching recorded data. ' D.Note]; end
    if trim.Verified && i<=7
        D.Note = sprintf('%s Trim reset at %.3f s.',D.Note,trim.Time_s);
        if i>1,D.BreakTime=trim.Time_s;end
    end
catch err
    D.Series = []; D.Note = ['Telemetry unavailable: ' err.message];
end
end

function [G,T,trim] = truth(folder,M)
% Cache only the selected track, keyed by file identity and modification stamp.
persistent prior saved track info
    if nargin==0,prior=[];saved=[];track=[];info=[];return;end
    f = checked(fullfile(folder,'GroundTruth','GroundTruthTelemetry.mat'));
s = dir(f); key = {f,s.bytes,s.datenum};
if ~isequal(key,prior)
    a = load(f,'GroundTruth'); g = a.GroundTruth;
    x = simulation.Track(g); reset = simulation.TrimInfo(x);
    saved = g; track = x; info = reset; prior = key;
end
G = saved; T = track; trim = info;
assert(numel(T.Time_s)==M.Telemetry.GroundTruthSampleCount,'Ground truth count mismatch.');
end

function data = stream(folder,sub,var)
data = struct(); f = fullfile(folder,sub,[sub '.mat']);
if ~isfile(f), return; end
a = load(checked(f),var); data = a.(var);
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

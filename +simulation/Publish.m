function b=Publish(b,compute)
%PUBLISH Single writer per UUID. Manifest rename is the commit point.
b.ID=['B12_' char(java.util.UUID.randomUUID())];
if isempty(b.Parent),b.Root=b.ID;end
info=simulation.Registry('reserve',b);
parts=strsplit(info.RelPath,'/');
p=simulation.SafePath('store',parts{:});assert(java.io.File(p).mkdirs(),'Simulation:Publish:Reserve','Branch already reserved.');
m=struct('Version','12.1','ID',b.ID,'Root',b.Root,'Parent',b.Parent,'Key',b.Key, ...
    'Status','Incomplete','Config',b.Config,'Type',b.Type,'Added',b.Added,'Events',b.Events, ...
    'Selection',b.Selection,'HumanName',info.Name,'Sequence',info.Sequence,'RelPath',info.RelPath, ...
    'Provenance',info.Provenance,'Environment',struct('MATLAB',version,'Aircraft',b.Config.Aircraft,'Engine',b.Config.Engine), ...
    'FingerprintKind','scientific-1','ApplicationVersion','MAJOR.Simulation/12.2', ...
    'Created',char(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'")));
record(p,'Started.json',m); clock=tic;
try
    b=compute(b); b.Seconds=toc(clock); b.Status='Completed';
    assert(strcmp(b.Fingerprint,simulation.Fingerprint(b.Config)), ...
        'Simulation:Publish:Changed','Source, model or code changed during computation.');
    if ~isempty(b.Navigation)
        b.Summary.NavigationSource=b.Navigation.Source;
        b.Summary.MeasurementReference='Result.mat:b.Navigation.Measurements';
        b.Summary.EstimationIDs={b.Navigation.EKF.EstimationID,b.Navigation.UKF.EstimationID};
    end
    if ~isempty(b.Forecast)
        b.Summary.ForecastModel=b.Forecast.Model;
        b.Summary.ForecastAssumptions=b.Forecast.Assumptions;
        b.Summary.CovarianceSource=b.Forecast.CovarianceSource;
        b.Summary.EndpointError_m=b.Forecast.EndpointError_m;
    end
    f=fullfile(p,'Result.mat'); save(f,'b','-v7.3');
    m.Result='Result.mat';m.SHA256=simulation.Digest('Result',{f});
    m.SHA256Convention='SHA256(UTF8("Result") || raw_SHA256_bytes(Result.mat))';
    m.ResultFileSHA256=simulation.FileSHA256(f);m.Status=b.Status;
    m.Seconds=b.Seconds;m.Validation=b.Validation;m.Realized=b.Realized;
    m.Summary=b.Summary;m.Fingerprint=b.Fingerprint;m.Eligible=b.Eligible;
    m.Assumptions=b.Assumptions;m.Analysis=b.Analysis;
    if isfield(b,'ParentFingerprint'),m.ParentFingerprint=b.ParentFingerprint;end
    if isfield(b,'FingerprintNote'),m.FingerprintNote=b.FingerprintNote;end
    record(p,'Manifest.json',m);
catch ex
    m.Status='Failed';m.Reason=ex.message;record(p,'Failed.json',m);rethrow(ex)
end
% Derived sidecars are never authoritative: a sidecar failure must not mark a
% completed and committed experiment as failed.
try
    sidecars(p,b,m);
catch ex
    warning('Simulation:Publish:Sidecar','Derived sidecar generation failed: %s',ex.message);
    sw=fullfile(p,'SidecarWarning.txt');fid=fopen(sw,'wb');
    if fid>=0,fprintf(fid,'%s\n',ex.message);fclose(fid);end
end
end
function sidecars(p,b,m)
% Human-readable derived sidecars. Never authoritative; safe to regenerate.
f=fullfile(p,'events.csv');fid=fopen(f,'wb');assert(fid>=0);cl=onCleanup(@()fclose(fid));
fprintf(fid,'Kind,Start_s,Value,Shape,Duration_s,Realized_s\n');
for i=1:numel(b.Events)
    r=nan;if numel(b.Realized)>=i,r=b.Realized(i);end
    fprintf(fid,'%s,%.8g,%.8g,%s,%.8g,%.8g\n',b.Events(i).Kind,b.Events(i).Start,b.Events(i).Value,b.Events(i).Shape,b.Events(i).Duration,r);
end
clear cl
f=fullfile(p,'metrics.csv');fid=fopen(f,'wb');assert(fid>=0);cl=onCleanup(@()fclose(fid));
fprintf(fid,'Metric,Value\n');
names=fieldnames(b.Summary);
for i=1:numel(names)
    v=b.Summary.(names{i});
    if isnumeric(v)&&isscalar(v),fprintf(fid,'%s,%.10g\n',names{i},v);end
end
clear cl
f=fullfile(p,'SUMMARY.md');fid=fopen(f,'wb');assert(fid>=0);cl=onCleanup(@()fclose(fid));
fprintf(fid,'# %s\n\n',m.HumanName);
fprintf(fid,'- Immutable ID: %s (short %s)\n- Sequence: %d\n- Type: %s\n- Provenance: %s\n',b.ID,b.ID(5:12),m.Sequence,m.Type,m.Provenance);
fprintf(fid,'- Source: %s   Scenario: S%d %s\n- Span: %.8g s   dt: %.8g s\n',b.Config.RunID,b.Config.Selector,b.Config.Scenario,b.Config.End,b.Config.Dt);
fprintf(fid,'- Selection: %s   Parent: %s   Root: %s\n',b.Selection,b.Parent,b.Root);
for i=1:numel(b.Events)
    r=nan;if numel(b.Realized)>=i,r=b.Realized(i);end
    fprintf(fid,'- Event: %s at %.8g s, value %.8g, %s, duration %.8g s, realized %.8g s\n',b.Events(i).Kind,b.Events(i).Start,b.Events(i).Value,b.Events(i).Shape,b.Events(i).Duration,r);
end
if isfield(b.Analysis,'Origin')
    fprintf(fid,'- Forecast: origin %.8g s, horizon %.8g s, filter %s, MC %d\n',b.Analysis.Origin,b.Analysis.Horizon,b.Analysis.Filter,b.Analysis.Count);
end
names=fieldnames(b.Summary);
for i=1:numel(names)
    v=b.Summary.(names{i});
    if isnumeric(v)&&isscalar(v),fprintf(fid,'- Metric %s: %.10g\n',names{i},v);end
end
fprintf(fid,'\nFingerprints\n\n- Configuration cache Key: %s\n- Scientific fingerprint (%s): %s\n- Application: %s\n- Result content digest (Digest convention): %s\n- Result file raw SHA-256: %s\n',m.Key,m.FingerprintKind,m.Fingerprint,m.ApplicationVersion,m.SHA256,m.ResultFileSHA256);
fprintf(fid,'\nLimitations: %s\n',m.Assumptions);
end
function record(p,name,m)
file=fullfile(p,name);
f=fullfile(p,sprintf('%s.%s.part',name,char(java.util.UUID.randomUUID())));
fid=fopen(f,'wb');assert(fid>=0);cl=onCleanup(@()fclose(fid));
s=unicode2native(jsonencode(m),'UTF-8');assert(fwrite(fid,s)==numel(s));clear cl
v=jsondecode(fileread(f));assert(strcmp(v.ID,m.ID) && strcmp(v.Status,m.Status));
[ok,msg]=movefile(f,file,'f');assert(ok,'Simulation:Publish:Commit','Cannot publish manifest: %s',msg);
end

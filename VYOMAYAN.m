function app=VYOMAYAN()
%VYOMAYAN Single-window flight reconstruction and simulation workstation.
root=fileparts(mfilename('fullpath'));

%% Release verification
if ~isfile(fullfile(fileparts(mfilename('fullpath')), ...
        'ValidateBuild.p'))
    error('VYOMAYAN:MissingComponent', ...
        'Required release component is missing.');
end

ValidateBuild();

other=findall(groot,'Type','figure','Tag','VYOMAYAN');
if ~isempty(other),figure(other(1));app=other(1).UserData;return;end
ink=[.045 .051 .062];card=[.088 .098 .117];white=[.94 .96 .98];orange=[1 .47 .11];mint=[.36 .89 .71];
modules={'Home','Flight Generation','Sensor Analysis','Reconstruction','Resilience','Flight Laboratory','Library','System'};
sub={{'Command centre','Flight deck'},{'New flight','Telemetry'},{'Overview','Channels'}, ...
    {'Combined','Preprocess','Estimate','Results'},{'Configure','Results','Monte Carlo'}, ...
    {'Flight View','What-If','Prediction','Analysis'},{'Active','Archives'},{'Readiness','History','Limitations','Documents'}};
about={'Quick start, readiness and flight instruments.','Create registered flights or inspect saved truth.', ...
    'Compare actual samples and quality by sensor.','Align measurements, then reconstruct the 15-state trajectory.', ...
    'Test sensor faults and recovery on matched branches.','Replay, branch and forecast a simulated flight.', ...
    'Search saved identities. Previewing does not run a model.','Review local dependencies, messages and research limitations.'};
subHelp={{'Readiness, recent flights and quick actions.','View the loaded flight without publishing.'}, ...
    {'Supply a scenario, noise seed and extra corruption.','Inspect saved positions, motion, commands and events.'}, ...
    {'See channel coverage and availability.','Choose a sensor quantity and compare its recorded samples.'}, ...
    {'Publish preprocessing followed by estimation.','Produce a new alignment revision only.','Use the exact active preprocessing revision.','Inspect only executed filters.'}, ...
    {'Define matched branches and sensor events.','Review saved errors, modes and recovery.','Compare repeated seeded trials.'}, ...
    {'Play recorded tracks or create a simulation baseline.','Branch the loaded source; never replace it.','Forward forecast inside the remaining flight, at most 5 s.','Compare branches and inspect uncertainty.'}, ...
    {'Inspect active entries, including failed slots.','Inspect historical records; publishing from archives is disabled.'}, ...
    {'Check resolution and local dependencies.','Review session activity, errors and warnings.','Read retained numerical failures and scope limits.','Read project documentation locally.'}};
blank=struct('Run','','PP','','ES','','ResDir','','Sim','','Archive',false,'Store','','Ref','','Time',0,'Camera','Follow aircraft','View',[],'Overlay','');
blank.Compatibility='';S=blank;busy=false;pending=[];dispose=[];history={};registry={};m=1;t=1;mini=false;start=[];
pages=cell(numel(modules),4);active=[];tabModule=0;tabButtons=[];fixedHelp={};
fig=uifigure('Name','VYOMAYAN   /   व्योमयान     •     Flight research','Visible','off','Color',ink,'Tag','VYOMAYAN','Position',[40 50 1290 780]);
fig.CloseRequestFcn=@(~,~)shutdown();fig.DeleteFcn=@(~,~)disposeApp();
outer=grid(fig,{'1x'},{'1x'},ink);outer.Scrollable='on';outer.Padding=0;
base=grid(outer,{53,'1x',32},{181,'1x'},ink);base.Padding=[10 6 10 6];
header=grid(base,{'1x'},{42,148,'1x',115,104,94},card);span(header,1,[1 2]);
b(header,'☰','Collapse or expand vertical navigation.',@collapse);
brand=label(header,'V Y O M A Y A N',orange);brand.FontSize=17;brand.FontWeight='bold';
crumb=label(header,'',white);crumb.FontSize=14;
mode=uidropdown(header,'Items',{'Beginner','Research'},'ValueChangedFcn',@changeMode);
help(mode,'Presentation only. Computations never change.',{'Show guidance before technical details.','Expand provenance, identifiers and diagnostics.'});
b(header,'Guide / F1','Browse help for every choice on this screen, including unselected options.',@guide);
b(header,'Quick start','Show a guided first flight and glossary.',@quick);
rail=grid(base,[{115} repmat({39},1,8) {'1x'}],{'1x'},card);rail.Scrollable='on';
logo=fullfile(root,'assets','VYOMAYAN_logo.png');
if isfile(logo),uiimage(rail,'ImageSource',logo,'ScaleMethod','fit');else,label(rail,'व्योमयान',orange);end
nav=gobjects(1,numel(modules));
for i=1:numel(modules),nav(i)=b(rail,modules{i},about{i},@()enter(i));end
main=grid(base,{34,35,'1x'},{'1x'},ink);main.Padding=0;
ctx=grid(main,{'1x'},{'1x',96,99},card);ctx.Padding=[8 2 3 2];
identity=uieditfield(ctx,'text','Editable','off');help(identity,'Copy active immutable IDs here. Empty fields have not been loaded.',{});
b(ctx,'Select IDs','Choose the exact run or a linked revision from the Library.',@()navigate(7,1));
b(ctx,'Clear','Detach every selection without deleting any record.',@clearAll);
tabs=grid(main,{'1x'},{'1x'},ink);tabs.Padding=0;
body=[];
bar=grid(base,{'1x'},{'1x',172},card);span(bar,3,[1 2]);bar.Padding=[8 2 8 2];
status=label(bar,'Checking local dependencies…',mint);elapsed=label(bar,'RESEARCH  /  NOT CERTIFIED',orange);elapsed.FontSize=11;
permanent=registry;fig.WindowKeyPressFcn=@key;
api=struct('go',@navigate,'run',@request,'help',@help,'chart',@chart,'load',@loadEntry,'say',@say,'remember',@remember,'progress',@progress,'research',@research,'guide',@guide);
app=struct('Figure',fig,'State',@state,'Navigate',@navigate,'Help',@inventory,'Busy',@isBusy,'History',@logbook,'Select',@selectID);
    function selectID(kind,id)
        index=vyom.ui.catalog(root);match=strcmp({index.Kind},kind)&strcmp({index.ID},id);
        assert(nnz(match)==1,'Select one unambiguous immutable ID.');loadEntry(index(match));
    end
fig.UserData=app;fig.AutoResizeChildren='off';fig.SizeChangedFcn=@(~,~)resize();
[ready,ok]=vyom.ui.readiness(root);navigate(1,1);resize();fig.WindowState='maximized';fig.Visible='on';
if ok,say('Ready  /  No experiment started. Choose Quick start for a walkthrough.');else,say('Check System > Readiness before running.',true);end
    function v=state(),v=S;end
    function v=isBusy(),v=busy;end
    function v=logbook(),v=history;end
    function v=research(),v=strcmp(mode.Value,'Research');end
    function changeMode(~,~),release();navigate(m,t);end
    function remember(k,v)
        if strcmp(k,'Ref')&&~isequal(v,S.Ref),release();end
        S.(k)=v;
    end
    function key(~,e),if strcmp(e.Key,'f1') && ~busy,guide();end,end
    function resize()
        p=fig.Position;outer.ColumnWidth={max(1000,p(3)-2)};outer.RowHeight={max(665,p(4)-2)};
    end
    function collapse()
        mini=~mini;w=[181 56];base.ColumnWidth={w(1+mini),'1x'};
        short={'HQ','GEN','SNS','EST','NAV','LAB','LIB','SYS'};
        for j=1:numel(nav),if mini,nav(j).Text=short{j};else,nav(j).Text=modules{j};end,end
    end
    function clearAll()
        if busy,return;end
        release();S=blank;vyom.ui.telemetry();vyom.ui.reconstruction();vyom.ui.sensors();say('Selection cleared. No saved record changed.');
        if isappdata(fig,'VyomResilienceDraft'),rmappdata(fig,'VyomResilienceDraft');end
        navigate(1,1);
    end
    function enter(j),navigate(j,1+(j==1 && (~isempty(S.Run)||~isempty(S.Sim))));end
    function release()
        if ~isempty(active),pages{active(1),active(2)}=[];active=[];end
        if ~isempty(dispose),fn=dispose;dispose=[];fn();end
        for ii=1:numel(pages)
            page=pages{ii};if isempty(page),continue;end
            if ~isempty(page.Close),page.Close();end
            delete(page.Panel);pages{ii}=[];
        end
        if isvalid(fig)&&isappdata(fig,'LabSource'),rmappdata(fig,'LabSource');end
    end
    function disposeApp()
        release();vyom.ui.telemetry();vyom.ui.reconstruction();vyom.ui.sensors();
    end
    function shutdown()
        if busy,say('The backend is still running. Close when verification finishes.',true);return;end
        release();delete(fig);
    end
    function navigate(j,k)
        if busy,return;end
        if ~isnumeric(j),j=find(strcmp(modules,j),1);end
        if ~isnumeric(k),k=find(strcmp(sub{j},k),1);end
        assert(~isempty(j)&&~isempty(k),'Unknown workstation page.');
        % Both guide overlays are direct children. Never walk parked scenes.
        delete(findall(main,'-depth',1,'Tag','ScreenGuide'));
        if ~isempty(pending),delete(pending);pending=[];body.Visible='on';end
        % Keep subtab handles alive across same-module clicks. Only cache pages
        % bound to the current verified selection. Never park a publishing dialog.
        if ~isempty(active)
            if isequal(active,[j k]),return;end
            if isappdata(body,'Suspend'),invoke=getappdata(body,'Suspend');invoke();end
            pages{active(1),active(2)}=struct('Panel',body,'Close',dispose,'Help',{registry(size(fixedHelp,1)+1:end,:)});
            body.Visible='off';dispose=[];active=[];
        else
            if ~isempty(dispose),fn=dispose;dispose=[];fn();end
            if ~isempty(body)&&isvalid(body),delete(body);end
        end
        m=j;t=k;
        crumb.Text=[modules{m} '    /    ' sub{m}{t}];
        [~,rid]=fileparts(S.ResDir);ids={S.Run,S.PP,S.ES,rid};
        if ~isempty(S.Sim),ids=[{vyom.ui.simName(S.Sim)} ids {S.Sim}];end
        ids=ids(~cellfun(@isempty,ids));
        identity.Value=strjoin(ids,'   /   ');if isempty(ids),identity.Value='No active flight   •   Select a saved ID or generate a flight';end
        if S.Archive,identity.Value=['ARCHIVE  ·  ' identity.Value];end
        identity.Tooltip=['Copy the full selection here. ' identity.Value];
        set(nav,'BackgroundColor',[.14 .16 .19],'FontColor',white);highlight(nav(m));
        if tabModule~=m
            delete(tabs.Children);registry=permanent;tabModule=m;
            tabs.ColumnWidth=repmat({'1x'},1,numel(sub{m}));tabButtons=gobjects(1,numel(sub{m}));
            for n=1:numel(sub{m}),tabButtons(n)=b(tabs,sub{m}{n},subHelp{m}{n},@()navigate(j,n));end
            fixedHelp=registry;
        end
        set(tabButtons,'BackgroundColor',[.14 .16 .19],'FontColor',white,'FontWeight','normal');highlight(tabButtons(k));
        registry=fixedHelp;page=pages{m,t};
        if ~isempty(page)
            body=page.Panel;dispose=page.Close;registry=[registry;page.Help];active=[m t];body.Visible='on';
            if isappdata(body,'Resume'),invoke=getappdata(body,'Resume');invoke(S.Time);end
            return
        end
        body=uipanel(main,'BorderType','none','BackgroundColor',card,'Tag','Workspace');span(body,3,1);
        try
            switch m
                case 1
                    if t==1,home();elseif ~isempty(S.Sim),dispose=vyom.ui.lab(body,root,S,'Flight View',api);else,inspect(@vyom.ui.telemetry);end
                case 2
                    if t==1,vyom.ui.configure(body,root,S,'New flight',api);else,inspect(@vyom.ui.telemetry);end
                case 3,inspect(@vyom.ui.sensors);
                case 4
                    if t==4,inspect(@vyom.ui.reconstruction);else,vyom.ui.configure(body,root,S,sub{m}{t},api);end
                case 5,dispose=vyom.ui.resiliencePanel(body,root,S,sub{m}{t},api);
                case 6,dispose=vyom.ui.lab(body,root,S,sub{m}{t},api);
                case 7,dispose=vyom.ui.library(body,root,S,sub{m}{t},api);
                case 8,systemPage();
            end
            if (m==6&&~isempty(S.Sim))||(m==3&&~isempty(S.Run))||(m==4&&t==4&&~isempty(S.ES))
                active=[m t];
            end
        catch err
            delete(body.Children);notice(err.message);say(err.message,true);
        end
    end
    function home()
        g=grid(body,{46,40,'1.5x',32,'1x'},{'1.1x','1x'},card);g.Padding=[20 16 20 16];
        h=label(g,'FLIGHT   /   COMMAND CENTRE',white);h.FontSize=21;h.FontWeight='bold';span(h,1,[1 2]);
        highlight(b(g,'New flight   →','Configure a new JSBSim flight or full reconstruction.',@()navigate(2,1)));
        b(g,'Open experiment','Browse without changing saved data.',@()navigate(7,1));
        memo(g,ready,'Read-only checks. A resolved function is not a license guarantee.');
        memo(g,{'FIRST FLIGHT','1   Configure a scenario or load an exact revision.','2   Compare ideal and corrupted sensor samples.','3   Run reconstruction and inspect uncertainty.','4   Branch a flight in the laboratory.','','Execution is not validation.  T12-10 FAIL — 117.67455 m'},'Beginner workflow. Use F1 for contextual definitions.');
        label(g,'RECENT   /   REGISTERED RUNS',orange);label(g,'RECENT   /   SIMULATIONS',orange);
        for category={'Run','Simulation'}
            try
                if strcmp(category{1},'Run')
                    r=jsondecode(fileread(fullfile(root,'production','RunRegistry.json')));idx=r.Runs;
                    if isempty(idx),names={};else,names={idx(strcmp({idx.Status},'REGISTERED')).RunID};end
                else
                    idx=simulation.DiscoverExperiments();if isempty(idx),names={};else,[~,order]=sort(string({idx.Created}));names={idx(order).ID};end
                end
                if isempty(names),names={'No saved entries'};end
                names=fliplr(names(max(1,end-5):end));
                if strcmp(category{1},'Simulation')&&startsWith(names{1},'B12_'),names=cellfun(@vyom.ui.simName,names,'UniformOutput',false);end
                memo(g,names,'Newest entries first. Select the matching record in Library.');
            catch err
                memo(g,{err.message},'Record index unavailable.');
            end
        end
    end
    function inspect(fn)
        if S.Archive,notice('Archive playback is isolated. Load a registered active revision to inspect its sensors or reconstruction.');return;end
        if isempty(S.Run)||(m==4 && isempty(S.ES)),notice('Select a registered run or the required estimation revision in Library first.');return;end
        g=grid(body,{35,'1x'},{'1x'},card);d=fn(root,S,'');
        row=grid(g,{'1x'},{'1x'},card);row.Padding=0;
        if m==3
            row.ColumnWidth={150,135,'1x',108};
            sensor=uidropdown(row,'Items',{'All sensors','GNSS','IMU','Magnetometer','Air data'},'ValueChangedFcn',@filter);
            help(sensor,'Filter recorded channels by instrument.',{'Show all sensors and overview.','Satellite position and velocity.','Body specific force and angular rate.','Body magnetic field.','Pressure and airspeed, not fused.'});
            kind=uidropdown(row,'Items',{'All analyses','Measurements','Noise / corruption','Quality'},'ValueChangedFcn',@filter);
            help(kind,'Filter the quantity list without changing data.',{'All channels and overview.','Compare measurements on their own clocks.','Realistic minus ideal at common timestamps.','Multi-sensor rates, availability and preprocessing flags.'});
        end
        pick=uidropdown(row,'Items',d.Options,'ValueChangedFcn',@draw);
        if m==3
            cut=uicheckbox(row,'Text','After trim','ValueChangedFcn',@draw,'Enable','off');
            help(cut,'Display only samples strictly after the verified trim instant. Turn off for the complete raw time history.',{});
        end
        if m==3 && t==2 && numel(d.Options)>1,pick.Value=d.Options{2};end
        help(pick,'Choose the recorded quantity. F1 explains each option.',d.Help);
        pane=uipanel(g,'BorderType','none','BackgroundColor',card);last=[];updateGraph=[];draw();
        function filter(varargin)
            mask=true(size(d.Options));noise=startsWith(d.Options,'Noise / corruption:');
            quality=~contains(d.Options,{'GNSS','IMU','Magnetometer','Air data'});
            if strcmp(kind.Value,'Quality'),sensor.Value='All sensors';mask=quality;
            else
                if ~strcmp(sensor.Value,'All sensors'),mask=contains(d.Options,sensor.Value);end
                if strcmp(kind.Value,'Measurements'),mask=mask&~quality&~noise;elseif strcmp(kind.Value,'Noise / corruption'),mask=mask&noise;end
            end
            pick.Items=d.Options(mask);help(pick,'Choose the recorded quantity. F1 explains each option.',d.Help(mask));draw();
        end
        function draw(varargin)
            try
                data=fn(root,S,pick.Value);
                if research(),data.Note=[data.Note newline 'Source: ' identity.Value];end
                if m==3
                    cut.Enable=isfield(data,'BreakTime');
                    if cut.Enable&&cut.Value
                        for z=1:numel(data.Series)
                            keep=data.Series(z).X>data.BreakTime;
                            data.Series(z).X=data.Series(z).X(keep);data.Series(z).Y=data.Series(z).Y(keep);
                        end
                        data.Title=sprintf('%s • after %.6g s only',data.Title,data.BreakTime);
                        data.Note=['Display only: reset and earlier samples hidden. Summary covers full history. ' data.Note];
                    end
                    if ~isempty(updateGraph)&&isequal(last,data.Title),return;end
                    if ~isempty(updateGraph)&&updateGraph(data),last=data.Title;return;end
                end
                delete(pane.Children);updateGraph=vyom.ui.chart(pane,data,api);last=data.Title;
            catch err
                delete(pane.Children);updateGraph=[];
                memo(grid(pane,{'1x'},{'1x'},card),{err.message},'Data unavailable.');say(err.message,true);
            end
        end
    end
    function chart(p,d),vyom.ui.chart(p,d,api);end
    function notice(text)
        g=grid(body,{'1x',42},{'1x'},card);memo(g,{text},'No result is substituted when a source is unavailable.');b(g,'Open Library','Select an exact saved identity.',@()navigate(7,1));
    end
    function systemPage()
        g=grid(body,{'1x'},{'1x'},card);
        switch t
            case 1,[ready,ok]=vyom.ui.readiness(root);txt=ready;
            case 2,txt=history;if isempty(txt),txt={'No session messages yet.'};end
            case 3,vyom.ui.limitationsPage(g,api);return
            case 4,vyom.ui.documents(g,root,api);return
        end
        g.RowHeight={32,'1x'};label(g,['SYSTEM   /   ' upper(sub{m}{t})],orange);
        memo(g,splitlines(join(string(txt(:)),newline+string(newline))),'Read-only diagnostic information. Execution is not scientific approval.');
    end
    function loadEntry(e)
        if busy,return;end
        try
            assert(ismember(upper(string(e.Status)),{'REGISTERED','SUCCESS','COMPLETED','PARTIAL'}),'Failed or incomplete: keep this ID for traceability; there is no loadable result.');
            next=blank;for field={'Run','PP','ES','ResDir','Sim','Archive','Store'},next.(field{1})=e.(field{1});end
            switch e.Kind
                case 'Simulation'
                    v=simulation.VerifyExperiment(e.ID,'Fast');
                    next.Compatibility=v.Compatibility;
                    assert(strcmp(v.Scope,'archive')==e.Archive,'The selected store and the resolved experiment differ. Refresh Library.');
                    if e.Archive,assert(startsWith(v.Path,[e.Store filesep],'IgnoreCase',true),'A different archive copy was resolved.');end
                    x=simulation.GetSimulationExport(e.ID);assert(strcmp(x.Schema,'MAJOR.Simulation/1.0')&&strcmp(x.Manifest.ID,e.ID),'Inconsistent export.');dest=[6 1];
                case 'Resilience'
                    manifest=resilience.LoadExperiment(e.ResDir);
                    if isfield(manifest,'MCID'),savedID=manifest.MCID;else,savedID=manifest.ExperimentID;end
                    assert(strcmp(savedID,e.ID)&&strcmpi(manifest.Status,e.Status),'Resilience identity or status changed. Refresh Library.');dest=[5 2];
                otherwise
                    assert(~e.Archive,'Historical run data are preview-only.');
                    mdata=jsondecode(fileread(fullfile(root,'production','Runs',e.Run,'RunMetadata.json')));assert(strcmp(mdata.Run.RunID,e.Run),'Inconsistent run identity.');dest=[1 2];
                    if ~isempty(e.PP)
                        pp=preprocessing.GetPreprocessingReport(e.PP);info=pp.Report.RunInfo;
                        assert(strcmp(info.RunID,e.Run)&&strcmp(info.PreprocessID,e.PP)&&strcmpi(info.Status,'SUCCESS'),'Invalid preprocessing ancestry.');dest=[3 1];
                    end
                    if ~isempty(e.ES)
                        es=estimation.GetEstimationReport(e.ES);info=es.Report.RunInfo;
                        assert(strcmp(info.RunID,e.Run)&&strcmp(info.PreprocessID,e.PP)&&strcmp(info.EstimationID,e.ES)&&strcmpi(info.Status,'SUCCESS'),'Invalid estimation ancestry.');dest=[4 4];
                    end
            end
            release();S=next;say(['Loaded  /  ' e.ID]);navigate(dest(1),dest(2));
        catch err
            say(err.message,true);
        end
    end
    function request(name,summary,fn)
        if busy||~isempty(pending),return;end
        if S.Archive,say('Read-only archive. Clear the selection before publishing.',true);return;end
        panel=uipanel(main,'BackgroundColor',card,'BorderType','none');span(panel,3,1);pending=panel;body.Visible='off';
        g=grid(panel,{42,'1x',40},{'1x','1x'},card);h=label(g,['CONFIRM   /   ' name],orange);span(h,1,[1 2]);
        warningText="Publishes through the backend. Earlier successful stages survive later failures. No cancellation during execution.";
        if strcmp(name,'Local response preview'),warningText="Runs off-line model identification only. No branch is published or replaced.";end
        a=memo(g,[reshape(splitlines(string(summary)),[],1);"";warningText],'Verify the exact source and requested parameters.');span(a,2,[1 2]);
        b(g,'Cancel','Return without publishing.',@cancel);highlight(b(g,'Confirm & execute','Run synchronously. Do not start another writer.',@execute));
        function cancel()
            delete(panel);body.Visible='on';pending=[];
        end
        function execute()
            if busy,return;end
            cancel();busy=true;start=tic;
            try
                progress(name);lastwarn('');
                for backend={'preprocessing.PreprocessRun','estimation.RunStateReconstruction','resilience.RunExperiment','resilience.RunResilienceMonteCarlo','simulation.CreateExperiment','simulation.RunBranch','simulation.LocalResponse','groundtruthtelemetry.RunJSBSim','RunFullPipeline'}
                    assert(startsWith(which(backend{1}),[root filesep],'IgnoreCase',true),'Unexpected source for %s. Check the project path.',backend{1});
                end
                mutex=System.Threading.Mutex(false,'Local\MAJOR_VYOMAYAN_PUBLISH');
                assert(mutex.WaitOne(int32(0)),'Another workstation is publishing. Try again later.');
                lock=onCleanup(@()mutex.ReleaseMutex());
                assert(isempty(getenv('MAJOR_SIM_STORE')),'Unexpected simulation store override.');
                assert(~isfile(simulation.SafePath('model','Telemetry.csv')),'Shared JSBSim output already exists; refusing to overwrite.');
                result=fn();progress('Verify identities');next=blank;
                if isfield(result,'Preview')
                    assert(strcmp(S.Sim,result.Source),'The preview belongs to a different simulation.');
                    clear lock
                    unlock();release();delete(body.Children);chart(body,result.Preview);
                    say('Temporary response estimate only. Load Flight View to return to saved data.');return
                elseif isfield(result,'Sim') && ~isempty(result.Sim)
                    x=simulation.GetSimulationExport(result.Sim);assert(strcmp(x.Manifest.ID,result.Sim)&&strcmp(x.Schema,'MAJOR.Simulation/1.0'),'Invalid export.');dest=[6 1];
                elseif isfield(result,'ResDir')
                    assert(isfolder(result.ResDir),'No saved resilience result.');dest=[5 2];
                elseif isfield(result,'ES') && ~isempty(result.ES),dest=[4 4];
                elseif isfield(result,'PP') && ~isempty(result.PP),dest=[3 1];
                else,dest=[2 2];
                end
                release();for fld=fieldnames(next)',if isfield(result,fld{1}),next.(fld{1})=result.(fld{1});end,end
                S=next;[warn,~]=lastwarn;if ~isempty(warn),say(warn,true);end
                msg='Execution returned  /  not scientific validation';if isfield(result,'Message'),msg=result.Message;end
            catch err
                unlock();say([name ' stopped: ' err.message],true);return
            end
            clear lock
            unlock();say(msg);navigate(dest(1),dest(2));
        end
    end
    function unlock(),busy=false;elapsed.Text=sprintf('Elapsed   %.2f s',toc(start));end
    function progress(text),say(['Running   /   ' text]);elapsed.Text=sprintf('Elapsed   %.2f s',toc(start));drawnow nocallbacks;end
    function say(text,warning)
        text=char(join(string(text),newline));details=text;
        for token=reshape(unique(regexp(text,'B12_[a-fA-F0-9-]{36}','match')),1,[])
            title=vyom.ui.simName(token{1});if strcmp(title,token{1}),continue;end
            text=strrep(text,token{1},title);
            details=strrep(details,token{1},[title '  ·  ' token{1}]);
        end
        history=[{[datestr(now,'HH:MM:SS') '   ' details]} history]; %#ok<DATST,TNOW1>
        status.Text=regexprep(text,'\s+',' ');status.Tooltip=details;status.FontColor=mint;if nargin>1 && warning,status.FontColor=orange;end
    end
    function help(h,desc,options)
        desc=char(desc);options=cellstr(string(options));if isprop(h,'Tooltip'),h.Tooltip=desc;end
        if isa(h,'matlab.ui.control.Button')||isa(h,'matlab.ui.control.DropDown')||isa(h,'matlab.ui.control.NumericEditField')||isa(h,'matlab.ui.control.EditField')||isa(h,'matlab.ui.control.TextArea')
            h.BackgroundColor=[.14 .16 .19];h.FontColor=white;
        elseif isa(h,'matlab.ui.control.CheckBox'),h.FontColor=white;
        end
        index=getappdata(h,'HelpIndex');
        if ~isempty(index)&&index<=size(registry,1)&&isequal(registry{index,1},h),registry(index,:)={h,desc,options};return;end
        if size(registry,1)>150,registry=registry(cellfun(@isvalid,registry(:,1)),:);end
        setappdata(h,'HelpIndex',size(registry,1)+1);
        registry(end+1,:)={h,desc,options};
    end
    function [rows,unbound]=inventory()
        rows=cell(0,3);
        unbound={};
        if nargout>1
            % Check the actual rendered controls independently of the registry.
            for kind={'Button','CheckBox','DropDown','EditField','NumericEditField','ListBox','Table','Slider','TextArea'}
                for obj=reshape(findall(fig,'-isa',['matlab.ui.control.' kind{1}]),1,[])
                    page=ancestor(obj,'uipanel');hidden=false;
                    while ~isempty(page),if strcmp(page.Tag,'Workspace')&&strcmp(page.Visible,'off'),hidden=true;break;end;page=ancestor(page.Parent,'uipanel');end
                    if hidden,continue;end
                    if isempty(obj.Tooltip)||~any(cellfun(@(x)isvalid(x)&&isequal(x,obj),registry(:,1)))
                        unbound{end+1}=[kind{1} ' ' obj.Tag]; %#ok<AGROW>
                    end
                end
            end
        end
        for q=1:size(registry,1)
            h=registry{q,1};if ~isvalid(h),continue;end
            name=erase(class(h),'matlab.ui.control.');if isprop(h,'Text'),name=char(join(string(h.Text),' '));elseif ~isempty(h.Tag),name=h.Tag;end
            if ismember(name,{'DropDown','EditField','NumericEditField','TextArea','Slider','ListBox','Table'}),name=regexp(registry{q,2},'^[^.\n]+','match','once');end
            rows(end+1,:)={name,'',registry{q,2}}; %#ok<AGROW>
            if isprop(h,'Items')
                opt=registry{q,3};
                for w=1:numel(h.Items)
                    s='MISSING';if w<=numel(opt),s=opt{w};end
                    rows(end+1,:)={name,char(h.Items{w}),s}; %#ok<AGROW>
                end
            end
        end
    end
    function guide()
        rows=inventory();str=string(rows(:,1));mask=~cellfun(@isempty,rows(:,2));str(mask)="    ↳ "+string(rows(mask,2));
        prior=findall(main,'-depth',1,'Tag','ScreenGuide');if ~isempty(prior),delete(prior);return;end
        pane=uipanel(main,'Tag','ScreenGuide','BackgroundColor',card,'BorderType','none');span(pane,3,1);
        g=grid(pane,{34,'1x'},{'1x',130},card);
        label(g,['GUIDE   /   ' crumb.Text '   /   Controls and all options'],orange);
        b(g,'Return   /   F1','Close help without changing your request.',@()delete(pane));
        area=memo(g,str+"   —   "+string(rows(:,3)),'Scroll for every available option. F1 closes this guide.');span(area,2,[1 2]);
    end
    function quick()
        delete(findall(main,'-depth',1,'Tag','ScreenGuide'));
        pane=uipanel(main,'Tag','ScreenGuide','BackgroundColor',card,'BorderType','none');span(pane,3,1);
        g=grid(pane,{36,'1x'},{'1x',132},card);label(g,'FIRST FLIGHT   /   Quick start',orange);
        b(g,'Return   /   F1','Close the walkthrough without changing the loaded flight.',@()delete(pane));
        text=sprintf(['1  Library → Active → select a run or completed branch → Load. Or use Flight Generation → New flight.\n\n' ...
            '2  Sensor Analysis compares ideal measurements to simulated readings. Reconstruction → Combined aligns samples and estimates position, velocity, attitude and biases.\n\n' ...
            '3  Flight Laboratory → Flight View creates a baseline. Pause after 3 s and use What-If. Compare to the parent, not just the root.\n\n' ...
            'F1 explains the current screen.\n\nGLOSSARY\nNED: north, east, down. GNSS: satellite navigation. IMU: specific force and rotation.\nEKF: local linearization. UKF: sigma points. RMSE: typical error size. NEES / NIS: uncertainty-scaled state errors / measurement innovations.']);
        h=memo(g,splitlines(string(text)),'Read the workflow and common abbreviations.');span(h,2,[1 2]);
    end
    function h=b(p,text,tip,fn),h=uibutton(p,'Text',text,'Interruptible','off','BusyAction','queue','ButtonPushedFcn',@(~,~)safe(fn));help(h,tip,{});end
    function safe(fn)
        if busy,return;end
        try
            fn();
        catch err
            say(err.message,true);
        end
    end
    function h=memo(p,text,tip),h=uitextarea(p,'Value',text,'Editable','off','FontSize',14);help(h,tip,{});end
    function highlight(h),h.BackgroundColor=orange;h.FontColor=ink;h.FontWeight='bold';end
    function h=label(p,v,c),h=uilabel(p,'Text',v,'FontColor',c,'FontSize',13);end
    function span(h,r,c),h.Layout.Row=r;h.Layout.Column=c;end
    function g=grid(p,r,c,col),g=uigridlayout(p,[numel(r),numel(c)],'BackgroundColor',col,'RowHeight',r,'ColumnWidth',c,'Padding',[6 5 6 5],'RowSpacing',6,'ColumnSpacing',7);end
end

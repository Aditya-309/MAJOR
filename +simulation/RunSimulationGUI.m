function app=RunSimulationGUI(visible)
%RUNSIMULATIONGUI Computed trajectory playback. Physics and rendering use separate clocks.
if nargin<1,visible='on';end
u=simulation.LabLayout();fig=u.Figure;src=u.Source;span=u.Span;slider=u.Slider;
status=u.Status;tree=u.Tree;compute=u.ComputeButton;speed=u.Speed;est=u.Estimator;
b=[];a=[];cursor=0;origin=0;busy=false;last=[];frames=0;row=1;page=1;
scene=[];d=[];lineTime=[];versionOK=false;playWhy='';catalog=[];rate=1;dragging=false;camDrag=[];inRender=false;inScene=false;
demoID='Run_001_20261213_205518';
clock=timer('ExecutionMode','fixedRate','Period',0.04,'BusyMode','drop','TimerFcn',@(~,~) tick());
fig.CloseRequestFcn=@(~,~) shutdown();fig.DeleteFcn=@(~,~) release();
clock.ErrorFcn=@(~,~)fail('Playback stopped. Reload the flight.');
slider.ValueChangedFcn=@(s,~)scrub(s.Value);slider.ValueChangingFcn=@(~,e)scrub(e.Value,true);
u.Start.ValueChangedFcn=@(s,~)scrub(s.Value);
u.PlayButton.ButtonPushedFcn=@(~,~)play();u.ResumeButton.ButtonPushedFcn=@(~,~)play();
u.PauseButton.ButtonPushedFcn=@(~,~)freeze();u.StopButton.ButtonPushedFcn=@(~,~)scrub(0);
u.RestartButton.ButtonPushedFcn=@(~,~)restart();u.BackButton.ButtonPushedFcn=@(~,~)step(-.1);
u.NextButton.ButtonPushedFcn=@(~,~)step(.1);speed.ValueChangedFcn=@(~,~)pace();
u.LoadButton.ButtonPushedFcn=@(~,~)safe(@loadFlight);u.Demo.ButtonPushedFcn=@(~,~)demo();
u.Refresh.ButtonPushedFcn=@(~,~)refresh();tree.SelectionChangedFcn=@(~,e)selectNode(e.SelectedNodes);
u.Ref.ValueChangedFcn=@(~,~)safe(@paint);compute.ButtonPushedFcn=@(~,~)safe(@branch);
u.Mode.ValueChangedFcn=@(~,~)options();u.Kind.ValueChangedFcn=@(~,~)defaults();
u.Sensor.ValueChangedFcn=@(~,~)defaults();u.Shape.ValueChangedFcn=@(~,~)options();
u.Details.ButtonPushedFcn=@(~,~)details();u.Camera.ValueChangedFcn=@(~,~)redraw();
u.Reset.ButtonPushedFcn=@(~,~)resetView();
u.FitAll.ButtonPushedFcn=@(~,~)fitMode('Full flight');

u.PlanScale.ValueChangedFcn=@(~,~)redraw();u.MarkerSize.ValueChangedFcn=@(~,~)redraw();
    u.Source.ValueChangedFcn=@(~,~)changeSource();u.Configure.ButtonPushedFcn=@(~,~)toggleSettings();
    u.Seed.ValueChangedFcn=@(~,~)updatePending();
u.Corrupt.ValueChangedFcn=@(~,~)corruptChanged();
for key={'CGNSS','CIMU','CAIR','CMAG'},u.(key{1}).ValueChangedFcn=@(~,~)corruptChanged();end
u.Delta.ValueChangedFcn=@(~,~)request();u.Bias.ValueChangedFcn=@(~,~)request();
u.Duration.ValueChangedFcn=@(~,~)editChanged();u.Horizon.ValueChangedFcn=@(~,~)editChanged();
u.Trials.ValueChangedFcn=@(~,~)editChanged();est.ValueChangedFcn=@(~,~)request();
u.PlanToggle.ValueChangedFcn=@(~,~)togglePlan();
u.ChartReset.ButtonPushedFcn=@(~,~)resetView();
for i=1:6,u.Layers(i).ValueChangedFcn=@(~,~)redraw();end
u.Flight.ButtonPushedFcn=@(~,~)tab(1);u.Analysis.ButtonPushedFcn=@(~,~)tab(2);u.Help.ButtonPushedFcn=@(~,~)tab(3);u.Library.ButtonPushedFcn=@(~,~)openLibrary();
u.Group.ValueChangedFcn=@(~,~)group();u.Metric.ValueChangedFcn=@(~,~)analyze();u.Ref.ValueChangedFcn=@(~,~)paint();
fig.AutoResizeChildren='off';fig.SizeChangedFcn=@(~,~)resize();refresh();corruptChanged();options();resize();wireInteractions();state('No flight loaded');fig.Visible=visible;
app=u;app.Load=@()safe(@loadFlight);app.Play=@play;app.Pause=@freeze;app.Seek=@scrub;
app.Compute=@()safe(@branch);app.Select=@(id)safe(@()choose(id));app.Current=@current;app.SceneState=@()sceneState();
    function openLibrary()
        % The Library loads through the returned app structure (Select/Current),
        % so it can confirm the immutable ID after loading.
        simulation.ExperimentLibrary(app);
    end
    function z=sceneState()
        z=scene;
    end
    function resetView()
        % Reset view is page-precise: an Analysis reset never drops a manual
        % scene camera, and a scene reset never touches analysis limits.
        if page==2
            u.ViewMem=[];analyze();return
        end
        ax=u.Axes;if isstruct(ax.UserData) && isfield(ax.UserData,'CamLock'),ax.UserData=rmfield(ax.UserData,'CamLock');end
        redraw();
    end
    function fitMode(m)
        u.Camera.Value=m;resetView();
    end
    function wireInteractions()
        % Wheel zoom and drag interaction driven directly on limits/camera
        % (R2024b uiaxes provide no native camera gestures). Wheel zooms about
        % the current target without translation; left-drag rotates around the
        % target; shift-drag pans independently.
        fig.WindowScrollWheelFcn=@scrollWheel;
        fig.WindowButtonDownFcn=@dragStart;
        fig.WindowButtonMotionFcn=@dragMove;
        fig.WindowButtonUpFcn=@(~,~)dragEnd();
        addlistener(u.Chart,'XLim','PostSet',@(~,~)markManual());
        addlistener(u.Chart,'YLim','PostSet',@(~,~)markManual());
        for prop={'XLim','YLim','ZLim','View'}
            addlistener(u.Axes,prop{1},'PostSet',@(~,~)markScene());
        end
    end
    function markScene()
        % Native toolbar zoom/pan/rotate and external callers update the same
        % manual-camera state as the wheel/drag handlers, so a user-chosen view
        % survives re-renders and Reset view clears it reliably.
        ax=u.Axes;
        if inScene || isempty(b) || ~isvalid(ax) || ~(isstruct(ax.UserData) && isfield(ax.UserData,'CamCache')),return;end
        xticks(ax,'auto');zticks(ax,'auto');
        [az,el]=view(ax);
        ext=[diff(ax.XLim) diff(ax.YLim) diff(ax.ZLim)]/2;
        L=struct('View',[az el],'Target',camtarget(ax),'Extent',ext,'Mode',u.Camera.Value);
        ax.UserData.CamCache=struct('Target',L.Target,'Extent',ext,'Mode',L.Mode);
        ax.UserData.CamLock=L;
    end
    function togglePlan()
        % Optional plan graph: hidden by default, full-width height view.
        if u.PlanToggle.Value
            u.Plan.Visible='on';u.Profiles.ColumnWidth={'1x','1x'};
        else
            u.Plan.Visible='off';u.Profiles.ColumnWidth={0,'1x'};
        end
        redraw();
    end
    function markManual()
        % Any manual change of the analysis limits (scroll zoom, drag, or an
        % external caller) is remembered and kept across timeline movement.
        if inRender || isempty(b) || ~isvalid(u.Chart),return;end
        u.ViewMem=struct('Metric',u.Metric.Value,'XLim',u.Chart.XLim,'YLim',u.Chart.YLim);
    end
    function inside=isOver(ax)
        inside=false;if ~isvalid(ax) || ~strcmp(ax.Visible,'on'),return;end
        p=getpixelposition(ax,true);cp=fig.CurrentPoint;
        inside=cp(1)>=p(1) && cp(1)<=p(1)+p(3) && cp(2)>=p(2) && cp(2)<=p(2)+p(4);
    end
    function scrollWheel(~,e)
        if isempty(b) || ~isvalid(fig),return;end
        f=0.85;if e.VerticalScrollCount<0,f=1/0.85;end
        if page==1 && isOver(u.Axes)
            zoomScene(f);
        elseif page==2 && isOver(u.Chart)
            zoomChart(f);
        end
    end
    function zoomScene(f)
        ax=u.Axes;
        if ~(isstruct(ax.UserData) && isfield(ax.UserData,'CamCache')),return;end
        L=ax.UserData.CamCache;tgt=L.Target;ext=max(L.Extent*f,1e-3);ext=min(ext,1e6);
        ax.XLim=tgt(1)+[-1 1]*ext(1);ax.YLim=tgt(2)+[-1 1]*ext(2);ax.ZLim=tgt(3)+[-1 1]*ext(3);
        ax.UserData.CamCache=struct('Target',tgt,'Extent',ext,'Mode',L.Mode);
        [az,el]=view(ax);
        ax.UserData.CamLock=struct('View',[az el],'Target',tgt,'Extent',ext,'Mode',L.Mode);
    end
    function zoomChart(f)
        ax=u.Chart;cp=ax.CurrentPoint;cx=cp(1,1);cy=cp(1,2);
        xl=ax.XLim;yl=ax.YLim;z=u.Zoom.Value;
        if ~strcmp(z,'Zoom: vertical'),xl=cx+f*(xl-cx);end
        if ~strcmp(z,'Zoom: horizontal'),yl=cy+f*(yl-cy);end
        if diff(xl)>0 && diff(yl)>0
            ax.XLim=xl;ax.YLim=yl;
            u.ViewMem=struct('Metric',u.Metric.Value,'XLim',xl,'YLim',yl);
        end
    end
    function dragStart(~,~)
        camDrag=[];
        if page~=1 || ~isOver(u.Axes) || isempty(b),return;end
        [az,el]=view(u.Axes);
        camDrag=struct('P',{fig.CurrentPoint},'View',[az el],'Target',camtarget(u.Axes),'Extent',currentExtent());
    end
    function dragMove(~,~)
        if isempty(camDrag),return;end
        p=fig.CurrentPoint;dp=p-camDrag.P;camDrag.P=p;ax=u.Axes;
        mods={};if isprop(fig,'CurrentModifier'),mods=fig.CurrentModifier;end
        if any(strcmp(mods,'shift'))
            % Independent pan: target and camera translate together.
            ext=camDrag.Extent;pos=getpixelposition(ax,true);
            [az,el]=view(ax);fv=-[sind(az)*cosd(el) -cosd(az)*cosd(el) sind(el)];fv=fv/norm(fv);
            r=cross(fv,[0 0 1]);if norm(r)<1e-6,r=[1 0 0];end
            r=r/norm(r);uv=cross(r,fv);
            s1=2*ext(1)/max(pos(3),1);s2=2*ext(2)/max(pos(4),1);
            move=-(dp(1)*s1)*r+(dp(2)*s2)*uv;
            camtarget(ax,camtarget(ax)+move);campos(ax,campos(ax)+move);
            camDrag.Target=camtarget(ax);
        else
            % Rotation strictly around the current target.
            v=camDrag.View;v(1)=v(1)+dp(1)*0.33;v(2)=min(89,max(-89,v(2)+dp(2)*0.33));
            view(ax,v);camDrag.View=v;
        end
        [az,el]=view(ax);
        L=struct('View',[az el],'Target',camtarget(ax),'Extent',currentExtent(),'Mode',u.Camera.Value);
        if isstruct(ax.UserData) && isfield(ax.UserData,'CamCache')
            ax.UserData.CamCache=struct('Target',L.Target,'Extent',L.Extent,'Mode',L.Mode);
            ax.UserData.CamLock=L;
        end
    end
    function dragEnd()
        camDrag=[];
    end
    function e=currentExtent()
        ax=u.Axes;e=[diff(ax.XLim) diff(ax.YLim) diff(ax.ZLim)]/2;
    end
    function resize()
        u.Viewport.ColumnWidth={'1x'};u.Viewport.RowHeight={'1x'};
        if fig.Position(3)<1340,u.Viewport.ColumnWidth={1340};end
        u.Scene.RowHeight{3}=min(205,max(140,round(fig.InnerPosition(4)*.185)));
        if fig.Position(4)<680,u.Viewport.RowHeight={680};end
        fitSide();
    end
    function fitSide()
        heights=u.Form.RowHeight;
        fixed=sum(cell2mat(heights([1:16 18])))+17*u.Form.RowSpacing;
        body=u.Body.RowHeight;
        available=fig.InnerPosition(4)-sum(cell2mat(body([1 2 4:6])))-5*u.Body.RowSpacing- ...
            sum(u.Body.Padding([2 4]))-sum(u.Side.Padding([2 4]));
        u.Side.RowHeight={max(fixed+84,available)};
    end
    function state(text)
        u.State.Text=text;ready=~isempty(b) && ~busy;playing=strcmp(text,'Playing');
        for key={'PlayButton','ResumeButton','RestartButton','StopButton','BackButton','NextButton','Start','Slider','Details','Camera','Reset','FitAll','Ref','Analysis','Zoom'}
            u.(key{1}).Enable=ready;
        end
        u.PauseButton.Enable=playing;u.PlayButton.Enable=ready && ~playing;u.ResumeButton.Enable=ready && ~playing;
        u.LoadButton.Enable=~busy;u.Demo.Enable=~busy;u.Refresh.Enable=~busy;u.Tree.Enable=ready;
        u.Tree.Visible=~isempty(b);
        compute.Enable=ready && versionOK && ~playing && round(cursor,8)>=3 && hasRoom();
    end
    function ok=hasRoom()
        bounds=simulation.LabTiming(u,b,row);ok=bounds.Room;
    end
    function fail(text)
        if ~isvalid(fig),return;end
        state('Failed');status.Text=['Request stopped: ' text];status.Tooltip=status.Text;
    end
    function selectNode(n)
        if isempty(n) || busy || isempty(b) || ~isvalid(n(1)),return;end
        id=n(1).NodeData;if ~strcmp(id,b.ID),safe(@()choose(id));end
    end
    function out=current()
        out=b;if ~isempty(out),out.Cursor=cursor;out.PlaybackFrames=frames;end
    end
    function name=scenarioName(selector,raw)
        raw=strrep(regexprep(raw,'([a-z])([A-Z])','$1 $2'),' And ',' and ');
        name=strtrim(sprintf('S%d %s',selector,raw));
    end
    function name=shortName(item)
        name=regexp(item.Name,'^SIM\d+','match','once');
        if isempty(name),name=[item.Type ' · ' item.Created(1:min(16,end))];end
    end
    function name=experimentName(item)
        name=[shortName(item) ' — ' scenarioName(item.Config.Selector,item.Config.Scenario)];
    end
    function refresh()
        previous=src.Value;
        r=jsondecode(fileread(simulation.SafePath('read','RunRegistry.json')));
        runs=r.Runs(strcmp({r.Runs.Status},'REGISTERED'));
        ids={runs.RunID};labels=cell(size(ids));
        for j=1:numel(runs)
            labels{j}=[strrep(ids{j},'_',' ') ' — ' scenarioName(runs(j).ScenarioSelector,runs(j).ScenarioName)];
        end
        for j=1:7
            ids{end+1}=sprintf('New S%d',j); %#ok<AGROW>
            labels{end+1}=sprintf('New scenario — S%d',j); %#ok<AGROW>
        end
        for pattern={'Resilience/EXP_*','Estimation/*/*__ES_*'}
            files=dir(fullfile(simulation.SafePath('read'),pattern{1}));
            for file=files([files.isdir])'
                ids{end+1}=file.name; %#ok<AGROW>
                labels{end+1}=strrep(strrep(strrep(file.name,'EXP_','Resilience — '),'__ES_',' — Estimate '),'_',' '); %#ok<AGROW>
            end
        end
        catalog=simulation.DiscoverExperiments();
        if ~isempty(b) && ~any(strcmp({catalog.ID},b.ID)),catalog=simulation.DiscoverExperiments('all');end
        for j=1:numel(catalog)
            ids{end+1}=catalog(j).ID;labels{end+1}=experimentName(catalog(j)); %#ok<AGROW>
        end
        src.ItemsData={};src.Items=labels;src.ItemsData=ids;
        if ismember(previous,ids),src.Value=previous;end
        updatePending();
    end
    function demo()
        freeze();src.Value=demoID;span.Value=30;u.Mode.Value='Physical What-If';u.Kind.Value='Aileron';
        u.Shape.Value='window';u.Duration.Value=2;changeSource();defaults();status.Text='Press Load for the 30 s demonstration.';
    end
    function defaults()
        levels=[.005 .002 .003 .01 .2 1 .2];u.Delta.Value=levels(strcmp(simulation.Channels(),u.Kind.Value));
        levels=[1 1 1 .5 2 .1 1e-6];u.Bias.Value=levels(strcmp(u.Sensor.ItemsData,u.Sensor.Value));options();
    end
    function options()
        m=find(strcmp(u.Mode.Items,u.Mode.Value));p=m==1 || m==4;n=m==2 || m==4;f=m==3;
        explain={'JSBSim • change a command or wind. Normalized units are not degrees.', ...
          'Change sensor data only. The physical flight stays the same.', ...
          'Forward filter • constant turn, not aircraft dynamics. Short, exploratory forecasts only.', ...
          'Command and sensor window start together. Use the tree for different times.'};
        captions={'Compute Alternative Flight','Reconstruct Navigation','Forecast from Estimate','Compute Combined Flight'};
        u.Explain.Text=explain{m};compute.Text=captions{m};
        prev=est.Value;est.Items={'None','EKF','UKF','Both'};
        inherited=~isempty(b) && any(~ismember({b.Events.Kind},simulation.Channels()));
        if f,est.Items={'EKF','UKF'};elseif n || inherited,est.Items={'EKF','UKF','Both'};end
        if ismember(prev,est.Items),est.Value=prev;else,est.Value=est.Items{1};end
        u.EstimatorLabel.Text='Reconstruction';if f,u.EstimatorLabel.Text='Forward estimate';end
        u.DurationLabel.Text='Duration (s)';if n,u.DurationLabel.Text='Sensor window (s)';end
        if n && p && ~strcmp(u.Shape.Value,'step'),u.DurationLabel.Text='Both durations (s)';end
        if startsWith(u.Kind.Value,'Wind'),u.DeltaLabel.Text='Wind change (m/s)';else,u.DeltaLabel.Text=[u.Kind.Value ' Δ (norm)'];end
        bias={'','','','Drop probability','NED bias (m)','Body offset (m/s²)','Body bias (T)'};
        u.BiasLabel.Text=bias{strcmp(u.Sensor.ItemsData,u.Sensor.Value)};
        names={'Kind','Shape','Delta','Sensor','Bias','Start','Duration','Estimator','Horizon','Trials'};
        visibleRows=[p p p n n&&~endsWith(u.Sensor.Value,'Loss') true n||(p&&~strcmp(u.Shape.Value,'step')) true f f];
        heights=u.Form.RowHeight;
        for j=1:numel(names)
            u.(names{j}).Visible=visibleRows(j);u.([names{j} 'Label']).Visible=visibleRows(j);heights{j+2}=27*visibleRows(j);
        end
        heights{17}='1x';u.Form.RowHeight=heights;
        fitSide();
        if ~isempty(b)
            timing();readout();
            if ~busy && strcmp(clock.Running,'off'),state(u.State.Text);guide();end
        end
        request();
    end
    function timing()
        bounds=simulation.LabTiming(u,b,row);
        if isempty(bounds.Field),return;end
        input=u.(bounds.Field);input.Enable=bounds.Room;
        if ~bounds.Room,input.Tooltip='Move earlier to fit this request.';return;end
        if input.Value>bounds.Maximum || input.Value<bounds.Minimum,input.Value=min(2,bounds.Maximum);end
        input.Tooltip=sprintf('%.4g to %.4g s allowed; %.4g s remaining.',bounds.Minimum,bounds.Maximum,bounds.Remaining);
    end
    function editChanged()
        % Editable request fields keep the bounds feedback and the plain-
        % language request summary current as the user types.
        if ~isempty(b),timing();end
        request();
    end
    function safe(fn)
        if busy,return;end
        freeze();busy=true;state('Computing');status.Text='Working locally • playback paused. Validated results save automatically.';drawnow nocallbacks;
        old=b; previous=cursor;oldRef=a;
        try
            fn();busy=false;state('Ready');status.Text='Press Play to watch. Pause at 3 s or later to change the flight. Initialization includes a trim reset.';
            if ~isempty(b.Parent),state('Completed');status.Text='Saved. Resume to compare, or open Analysis to inspect the differences.';end
            if ~versionOK,status.Text=['Playback only: ' playWhy];end
            if ~isempty(b.Navigation) && ~strcmp(b.Navigation.Source,'Regenerated'),status.Text='Imported overlay only. Branches regenerate sensor history.';end
        catch ex
            fprintf('C12 GUI error %s at %s:%d: %s\n',ex.identifier,ex.stack(1).name,ex.stack(1).line,ex.message);
            b=old;a=oldRef;cursor=previous;busy=false;fail(ex.message);
        end
    end
    function loadFlight()
        % §10: ordinary source loading never overwrites the user's camera
        % choice; 'Follow aircraft' remains the documented default.
        id=src.Value;cursor=0;u.Duration.Value=2;
        if strcmp(u.Mode.Value,'Physical What-If'),est.Items={'None','EKF','UKF','Both'};est.Value='None';end
        if startsWith(id,'B12_'),choose(id);return;end
        if startsWith(id,'New S')
            b=simulation.CreateExperiment(sscanf(id,'New S%d'),span.Value,u.Seed.Value,'user',corruptionRecord());
        elseif startsWith(id,'EXP_') || contains(id,'__ES_')
            nav=simulation.ImportNavigation(id);b=simulation.CreateExperiment(nav.RunID,span.Value);b.Navigation=nav;
        else
            b=simulation.CreateExperiment(id,span.Value);
        end
        paint();
    end
    function choose(id)
        b=simulation.LoadExperiment(id);paint();src.Value=b.ID;updatePending();
    end
    function branch()
        [ev,selection,an]=simulation.LabControls(u,b,cursor);
        b=simulation.RunBranch(b.ID,ev,selection,an);paint();
    end
    function c=corruptionRecord()
        % Effective Block 8 measurement-corruption record (severity percent).
        c=struct('Preset',u.Corrupt.Value, ...
            'Definition','Block 8 SensorSimulationConfig severity percent (0-100)', ...
            'GNSS',u.CGNSS.Value,'IMU',u.CIMU.Value,'Airspeed',u.CAIR.Value,'Magnetometer',u.CMAG.Value);
    end
    function corruptChanged()
        custom=strcmp(u.Corrupt.Value,'Custom severity');st='off';
        if custom,st='on';end
        for kx={'CGNSS','CIMU','CAIR','CMAG'}
            u.(kx{1}).Enable=st;
            if ~custom,u.(kx{1}).Value=0;end
        end
        updatePending();
    end
    function changeSource()
        u.Settings.Visible=startsWith(src.Value,'New S');updatePending();
    end
    function toggleSettings()
        u.Settings.Visible=~strcmp(u.Settings.Visible,'on');updatePending();
    end
    function updatePending()
        saved=startsWith(src.Value,'B12_');fresh=startsWith(src.Value,'New S');
        u.Configure.Visible=fresh;
        if ~fresh,u.Settings.Visible='off';end
        expanded=strcmp(u.Settings.Visible,'on');
        u.SpanBox.Visible=~saved && (~fresh || expanded);
        u.SourceGrid.ColumnWidth={58,'1x',92,128*strcmp(u.SpanBox.Visible,'on'),108*fresh,210};
        u.Configure.Text='Settings';if expanded,u.Configure.Text='Hide settings';end
        u.SourceGrid.RowHeight={30,30*expanded,38};u.Body.RowHeight{2}=72+30*expanded;fitSide();
        if isempty(b) || ~strcmp(src.Value,b.ID)
            u.Pending.Text='Pending selection  ·  press Load';u.Pending.FontColor=u.Orange;
        else
            u.Pending.Text='Viewing saved experiment';u.Pending.FontColor=u.White;
        end
    end
    function s=identityText(item)
        cr='Block 8: not recorded';
        if isfield(b.Config,'Corruption') && isstruct(b.Config.Corruption)
            q=b.Config.Corruption;
            cr=sprintf('Block 8: GNSS %g%%   IMU %g%%   Air %g%%   Mag %g%%',q.GNSS,q.IMU,q.Airspeed,q.Magnetometer);
            if ~any([q.GNSS q.IMU q.Airspeed q.Magnetometer]),cr='Block 8: 0% extra on all sensors (noise may remain)';end
        end
        changes={};
        for j=1:numel(b.Events)
            e=b.Events(j);kind=replace(e.Kind,{'WindE','WindN','WindD','GNSSLoss'},{'East wind','North wind','Down wind','GNSS loss'});
            if ~endsWith(e.Kind,'Loss'),kind=sprintf('%s %+.4g',kind,e.Value);end
            txt=sprintf('%s at %g s',kind,e.Start);
            if ~strcmp(e.Shape,'step'),txt=sprintf('%s (%s, %g s)',txt,e.Shape,e.Duration);end
            changes{end+1}=txt; %#ok<AGROW>
        end
        if numel(changes)>3,changes=[changes(1:2) {sprintf('+%d more in Details',numel(changes)-2)}];end
        if ~isempty(b.Forecast)
            changes{end+1}=sprintf('Forecast at %g s · %g s horizon',b.Forecast.Origin_s,b.Forecast.Horizon_s);
            if ~isempty(b.MC) && isfield(b.MC,'Count'),changes{end}=[changes{end} sprintf(' · %d MC pairs',b.MC.Count)];end
        end
        if isempty(changes),changes={'No saved interventions'};end
        estTxt='none';
        if ~isempty(b.Navigation)
            en={};
            if isfield(b.Navigation,'EKF') && ~isempty(b.Navigation.EKF.Time_s),en{end+1}='EKF';end
            if isfield(b.Navigation,'UKF') && ~isempty(b.Navigation.UKF.Time_s),en{end+1}='UKF';end
            if isempty(en),estTxt='requested, not present';else,estTxt=strjoin(en,' + ');end
        end
        s=sprintf(['  Loaded   %s     |     %s     |     %.6g s     |     %s     |     Estimator: %s\n' ...
            '  %s     |     %s'],experimentName(item),b.Config.Aircraft,b.Track.Time_s(end), ...
            item.Created(1:min(10,end)),estTxt,cr,strjoin(changes,'   ·   '));
    end
    function s=shortCaption(note)
        % Keep the caveat sentences the acceptance checks assert; the full
        % scientific limitation text remains in the tooltip.
        protected={'After-trim display','stored data are unchanged','compared with itself', ...
            'No applicable data','Simulated data'};
        sParts=strtrim(strsplit(note,'. '));
        keepIt=false(1,numel(sParts));
        for si=1:numel(sParts)
            keepIt(si)=si==1 || contains(lower(sParts{si}),'mode');
            for sp=protected
                if contains(sParts{si},sp{1}),keepIt(si)=true;end
            end
        end
        s=strjoin(sParts(keepIt),'. ');
    end
    function paint()
        assert(~isempty(b),'Simulation:GUI:Empty','Load a source first.');
        a=b;catalog=simulation.DiscoverExperiments('all');
        if ~isempty(b.Parent)
            refItems={'Immediate parent','Original root flight'};refIDs={b.Parent,b.Root};
            for k=1:numel(catalog)
                c=catalog(k);
                if ~strcmp(c.ID,b.ID) && strcmp(c.Root,b.Root) && isfield(c,'Config') && ...
                        c.Config.Selector==b.Config.Selector && abs(c.Config.End-b.Config.End)<1e-9 && ...
                        abs(c.Config.Dt-b.Config.Dt)<1e-9
                    refItems{end+1}=['Branch: ' shortName(c)];refIDs{end+1}=c.ID; %#ok<AGROW>
                end
            end
            u.Ref.Items=refItems;
            sel=find(strcmp(u.Ref.Items,u.Ref.Value),1);
            if isempty(sel),sel=1;u.Ref.Value=refItems{1};end
            a=simulation.LoadExperiment(refIDs{sel});
        end
        v=simulation.VerifyExperiment(b.ID,'Fast');versionOK=b.Eligible && v.ScientificallyVerified;playWhy=v.Why;
        u.Trim=simulation.TrimInfo(b.Track);
        if ~isfield(u,'TrimFor') || ~strcmp(u.TrimFor,b.ID),u.Layers(6).Value=u.Trim.Verified;u.TrimFor=b.ID;end
        u.Layers(6).Enable='off';if u.Trim.Verified,u.Layers(6).Enable='on';end
        if b.Config.End>=5,span.Value=b.Config.End;end
        if ~isempty(b.Parent) && ~strcmp(b.Selection,'None') && ismember(b.Selection,est.Items),est.Value=b.Selection;end
        lo=trimLo();
        slider.Limits=[lo b.Track.Time_s(end)];slider.MajorTicks=linspace(lo,b.Track.Time_s(end),7);
        slider.MajorTickLabels=cellstr(compose('%.4g',slider.MajorTicks));snap(cursor);timing();
        d=simulation.CompareTrajectories(a.Track,b.Track);
        item=catalog(find(strcmp({catalog.ID},b.ID),1));
        u.SourceInfo.Text=identityText(item);
        u.SourceInfo.Tooltip='0% means no additional Block 8 corruption. Measurements may still contain noise.';
        if ~isfield(u,'DisplayedID') || ~strcmp(u.DisplayedID,b.ID)
            if ~ismember(b.ID,src.ItemsData),refresh();end
            src.Value=b.ID;u.DisplayedID=b.ID;
        end
        updatePending();
        u.Summary.Text=sprintf('Separation from reference   ·   peak %.3f m   /   final %.3f m',d.Maximum,d.Final);
        if strcmp(a.ID,b.ID)
            u.Baseline.Text='Original flight · no alternative selected.';
        else
            target=catalog(find(strcmp({catalog.ID},a.ID),1));
            u.Baseline.Text=['Reference: ' experimentName(target)];
        end
        delete(tree.Children);nodes(tree,b.Root,catalog);expand(tree,'all');
        u.Layers(1).Enable=~isempty(b.Parent);u.Layers(2).Enable=~isempty(b.Parent);
        if isempty(b.Parent),u.Layers(1).Value=true;end
        u.Layers(3).Enable=~isempty(b.Navigation) && ~isempty(b.Navigation.EKF.Time_s);
        u.Layers(4).Enable=~isempty(b.Navigation) && ~isempty(b.Navigation.UKF.Time_s);
        u.Layers(5).Enable=~isempty(b.Forecast);lineTime=[];options();redraw();if page==2,analyze();end
    end
    function nodes(parent,id,list)
        item=list(strcmp({list.ID},id));txt='Original flight';
        if isempty(item)
            txt='(outside the experiment library)';
        elseif ~isempty(item.Added)
            label=strjoin({item.Added.Kind},' + ');
            label=replace(label,{'WindE','WindN','WindD','GNSSLoss'},{'East wind','North wind','Down wind','GNSS loss'});
            txt=sprintf('%s at %.4g s',label,item.Added(1).Start);
        elseif ~isempty(item.Parent)
            txt=['Replay  /  ' item.Selection];if isfield(item.Analysis,'Origin'),txt=sprintf('Forecast at %.3g s',item.Analysis.Origin);end
        end
        if ~isempty(item)
            nm=shortName(item);
            if strcmp(item.Scope,'archive'),nm=[nm ' (archive)'];end
            txt=[txt '  ·  ' nm];
        end
        n=uitreenode(parent,'Text',txt,'NodeData',id);
        if strcmp(id,b.ID),tree.SelectedNodes=n;end
        for k=find(strcmp({list.Parent},id)),nodes(n,list(k).ID,list);end
    end
    function details()
        if isempty(b),return;end
        trimNote='No verified initialization reset in this track.';if isfield(u,'Trim') && isstruct(u.Trim),trimNote=u.Trim.Note;end
        item=catalog(find(strcmp({catalog.ID},b.ID),1));
        lines={item.Name;b.ID;['Source: ' b.Config.RunID];['Parent: ' b.Parent];['Root: ' b.Root];['Compared to: ' a.ID]; ...
            ['Created: ' item.Created];sprintf('Seed: %g (%s)',b.Config.Seed,b.Config.SeedSource); ...
            ['Scientific fingerprint: ' item.Fingerprint];['Content digest: ' item.SHA256]; ...
            sprintf('Completed • %.3f s available • %.3f s requested',b.Track.Time_s(end),b.Config.End); ...
            trimNote;'Flight changes start at 3 s. Display filtering never modifies stored data.'};
        if isfield(item,'ResultFileSHA256'),lines{end+1}=['File SHA-256: ' item.ResultFileSHA256];end
        for j=1:numel(b.Events)
            e=b.Events(j);tag='Inherited';if j>numel(b.Events)-numel(b.Added),tag='Added';end
            lines{end+1}=sprintf('%s: %s %s %+.5g for %.3g s • %.4f → %.4f s',tag,e.Kind,e.Shape,e.Value,e.Duration,e.Start,b.Realized(j));
        end
        folders=dir(fullfile(simulation.SafePath('store'),'B12_*'));
        for j=find([folders.isdir])
            id=folders(j).name;if any(strcmp({catalog.ID},id)),continue;end
            tag='Incomplete';if isfile(simulation.SafePath('store',id,'Failed.json')),tag='Failed';end
            lines{end+1}=[tag ' • ' id];
        end
        uialert(fig,strjoin(lines,newline),'Flight history and storage','Icon','info','Interpreter','none');
    end
    function redraw()
        if isempty(b),return;end
        lo=trimLo();if cursor<lo,snap(lo);end
        slider.Limits=[lo b.Track.Time_s(end)];slider.MajorTicks=linspace(lo,b.Track.Time_s(end),7);
        slider.MajorTickLabels=cellstr(compose('%.4g',slider.MajorTicks));
        inScene=true;
        try
            scene=simulation.LabScene(u,b,a,d,cursor);
        catch err
            inScene=false;rethrow(err);
        end
        inScene=false;
        frame();
        if ~busy && ~strcmp(clock.Running,'on'),state('Paused');end
    end
    function tab(index)
        if busy,return;end
        page=index;u.Scene.Visible=page==1;u.Stats.Visible=page==2;u.Guide.Visible=page==3;
        buttons=[u.Flight u.Analysis u.Help];set(buttons,'BackgroundColor',u.Card,'FontColor',u.White);
        set(buttons(page),'BackgroundColor',u.Orange,'FontColor',u.Ink);
        if page==2,group();elseif page==1 && ~isempty(b),frame();end
    end
    function group()
        choices={{'Separation','Altitude','Speed','Attitude','Speed comparison','Attitude comparison','Roll comparison','Pitch comparison','Yaw comparison','Along and cross'}, ...
          {'Relative NED','North component','East component','Down component','Horizontal separation','3D separation','Along-track deviation','Cross-track deviation','Signed altitude difference','Intervention magnification'}, ...
          {'Estimation error','Navigation modes','Recovery'}, ...
          {'Forecast versus flight','Forecast versus flight (North)','Forecast versus flight (East)','Forecast versus flight (Down)','Forecast error','Covariance','Monte Carlo','Monte Carlo (North)','Monte Carlo (East)','Monte Carlo (Down)'}, ...
          {'Sensitivity','Matched effects','Convergence'}};
        u.Metric.Items=choices{strcmp(u.Group.Items,u.Group.Value)};analyze();
    end
    function analyze()
        lineTime=[];if isempty(b),return;end
        keep=[];if isfield(u,'ViewMem') && isstruct(u.ViewMem) && strcmp(u.ViewMem.Metric,u.Metric.Value),keep=u.ViewMem;end
        inRender=true;
        try
            [capNote,onClock]=simulation.PlotAnalysis(u.Chart,b,a,u.Metric.Value,u.Layers(6).Value,keep);
            if startsWith(capNote,'No applicable data')
                metric=u.Metric.Value;
                if strcmp(metric,'Recovery')
                    why='No confirmed recovery delay was recorded. A missing delay is not zero.';
                elseif ismember(metric,{'Estimation error','Navigation modes'})
                    why='Load a flight with saved EKF or UKF reconstruction data.';
                elseif startsWith(metric,'Monte Carlo') || strcmp(u.Group.Value,'Sensitivity and statistics')
                    why='Load an experiment with saved Monte Carlo pairs.';
                else
                    why='Load a saved forecast with a prediction horizon.';
                end
                capNote=[metric ' is unavailable. ' why];
            end
            u.Caption.Text=shortCaption(capNote);u.Caption.Tooltip=capNote;
            if contains(capNote,'is unavailable.'),u.Caption.Text=capNote;end
        catch err
            inRender=false;rethrow(err);
        end
        inRender=false;
        if onClock,lineTime=xline(u.Chart,cursor,':','Color',u.Orange,'HandleVisibility','off');end
    end
    function step(amount)
        scrub(cursor+amount);
    end
    function snap(t)
        t=max(trimLo(),t);[~,row]=min(abs(b.Track.Time_s-t));cursor=b.Track.Time_s(row);
    end
    function lo=trimLo()
        lo=0;
        if u.Layers(6).Value
            lo=3;if isfield(u,'Trim') && isstruct(u.Trim) && u.Trim.Verified,lo=u.Trim.Time_s;end
        end
    end
    function scrub(t,live)
        if busy || isempty(b),return;end
        dragging=nargin>1 && live;
        if strcmp(clock.Running,'on'),stop(clock);state('Paused');end
        if dragging,compute.Enable='off';end
        snap(t);frame();
        if ~dragging,state('Paused');timing();guide();end
    end
    function guide()
        if ~versionOK,status.Text=['Playback only: ' playWhy];
        elseif round(cursor,8)<3,status.Text='Initialization and trim • choose 3 s or later to change the flight.';
        elseif ~hasRoom(),status.Text='Not enough time left for this mode. Drag backward or change the request.';
        else,status.Text='Choose what to change. Compute saves a new alternative; Resume compares at the same time.';end
        request();
    end
    function request()
        % Plain-language summary of what will be computed: units, limits and
        % the requested start/duration. Shown before computation.
        if isempty(b)
            u.Request.Text='NEW REQUEST (not computed yet): load a flight, then choose what to change.';
            compute.Tooltip='Load a flight first.';
            return
        end
        mode=u.Mode.Value;lim=sprintf('allowed start %.4g to %.4g s',3,b.Track.Time_s(end));
        if strcmp(mode,'Future Prediction')
            u.Request.Text=sprintf(['NEW REQUEST (not computed yet): %s forecast from the estimate at %.4g s, horizon %.2f s, ' ...
                'Monte Carlo %s pairs. Hypothesis: straight track, rate SD 1°/s. %s.'],u.Estimator.Value,u.Start.Value,u.Horizon.Value,u.Trials.Value,lim);
        elseif strcmp(mode,'Navigation What-If')
            if endsWith(u.Sensor.Value,'Loss')
                u.Request.Text=sprintf(['NEW REQUEST (not computed yet): %s — a binary outage (sensor unavailable), not a bias — ' ...
                    'starting %.4g s for %.2f s. Changes measurements only; physical truth is unchanged. %s.'], ...
                    u.Sensor.Value,u.Start.Value,u.Duration.Value,lim);
            else
                u.Request.Text=sprintf(['NEW REQUEST (not computed yet): %s sensor event (bias %.4g, sensor units), starting %.4g s for %.2f s. ' ...
                    'Changes measurements only; physical truth is unchanged. %s.'],u.Sensor.Value,u.Bias.Value,u.Start.Value,u.Duration.Value,lim);
            end
        elseif strcmp(mode,'Combined Experiment')
            u.Request.Text=sprintf(['NEW REQUEST (not computed yet): %s (%s, %s) plus %s sensor event, starting %.4g s ' ...
                'for %.2f s. %s.'],u.Kind.Value,u.Shape.Value,unitText(),u.Sensor.Value,u.Start.Value,u.Duration.Value,lim);
        else
            dur='';
            if ~strcmp(u.Shape.Value,'step'),dur=sprintf(' for %.2f s',u.Duration.Value);end
            u.Request.Text=sprintf('NEW REQUEST (not computed yet): %s %s of %s, starting %.4g s%s. %s.', ...
                u.Kind.Value,u.Shape.Value,unitText(),u.Start.Value,dur,lim);
        end
        if ~versionOK
            compute.Tooltip='Unavailable: this experiment is playback only. Load the source flight as a fresh experiment.';
        elseif round(cursor,8)<3
            compute.Tooltip='Unavailable: move the timeline to 3 s or later (after initialization and trim).';
        elseif ~hasRoom()
            compute.Tooltip='Unavailable: not enough flight remains for this mode. Move the timeline back.';
        else
            compute.Tooltip='Saves a new alternative experiment and compares it with the reference.';
        end
    end
    function s=unitText()
        % Wind is a physical speed; control channels are normalized commands.
        if startsWith(u.Kind.Value,'Wind')
            s=sprintf('%.4g m/s',u.Delta.Value);
        else
            s=sprintf('%.6g normalized command (fraction of control range, not degrees)',u.Delta.Value);
        end
    end
    function frame()
        if page==1,scene.Update(row);end
        if page==2 && ~isempty(lineTime) && isvalid(lineTime),lineTime.Value=cursor;end
        if ~dragging,slider.Value=cursor;end
        u.Start.Value=cursor;u.Clock.Text=sprintf('%.2f / %.2f s',cursor,b.Track.Time_s(end));
        request();
        u.Progress.ColumnWidth={max(1,round((fig.Position(3)-50)*cursor/b.Track.Time_s(end))),'1x'};
        readout();
    end
    function readout()
        T=b.Track;v=T.V(row,:);angles=rad2deg(T.Euler(row,:));up=-T.P(row,3);navTxt='';
        if ~isempty(b.Navigation)
            nav='not available';
            for filter={'EKF','UKF'}
                q=b.Navigation.Modes.(filter{1});if isempty(q),continue;end
                k=find(q.Time_s<=round(cursor,8),1,'last');if isempty(k),continue;end
                nav=[filter{1} ' ' char(string(q.Mode(k)))];break
            end
            % No reconstruction: the Nav segment is omitted entirely.
            navTxt=sprintf('   /   Nav: %s',nav);
        end
        tas=sprintf('%.2f',T.Airspeed(row));if ~isfinite(T.Airspeed(row)),tas='N/A';end
        u.Live.Text=sprintf(['  MSL %.2f m   /   Relative %+.2f m   /   TAS %s   Ground %.2f   Climb %+.2f m/s\n' ...
            '  Heading (yaw) %06.2f°   /   Roll %+.2f°   Pitch %+.2f°'], ...
            T.Anchor.Altitude_m+up,up,tas,hypot(v(1),v(2)),-v(3),mod(angles(3),360),angles(1:2));
        u.Live.Text=[u.Live.Text navTxt];
        % Match the comparison row by TIMESTAMP: the comparison grid shares
        % samples with the track grid but not its row numbers.
        jd=find(abs(d.Time_s-cursor)<1e-8,1);
        if ~isempty(jd)
            u.Distance.Text=sprintf('H %.3f   |V| %.3f   Δh %+.3f   3D %.3f m',d.Horizontal(jd),d.Vertical(jd),d.Altitude(jd),d.Separation(jd));
        else,u.Distance.Text='No simultaneous reference';end
        val=T.U(row,strcmp(simulation.Channels(),u.Kind.Value));unit='normalized';if startsWith(u.Kind.Value,'Wind'),unit='m/s';end
        channel=u.Kind.Items{strcmp(u.Kind.ItemsData,u.Kind.Value)};
        % Playback-time command readout belongs to the live distance line, not
        % to the saved reference-experiment summary (§9 separation of concerns).
        u.Distance.Text=[u.Distance.Text '   |   Now: ' sprintf('%s %+.5g %s',channel,val,unit)];
        if ~isfinite(val),u.Distance.Text=[u.Distance.Text ' (command not available)'];end
    end
    function tick()
        if busy || ~isvalid(fig) || ~strcmp(clock.Running,'on'),return;end
        snap(origin+toc(last)*rate);frame();frames=frames+1;
        if cursor>=slider.Limits(2),freeze();state('Completed');end
    end
    function pace()
        if strcmp(clock.Running,'on'),origin=origin+toc(last)*rate;last=tic;end
        rate=str2double(speed.Value);
    end
    function restart()
        scrub(0);play();
    end
    function play()
        if isempty(b) || busy || strcmp(clock.Running,'on'),return;end
        if cursor>=slider.Limits(2),snap(0);frame();end
        dragging=false;state('Playing');status.Text='Pause at the instant you want to change.';
        origin=cursor;rate=str2double(speed.Value);last=tic;start(clock);
    end
    function freeze()
        if isvalid(clock) && strcmp(clock.Running,'on')
            snap(origin+toc(last)*rate);stop(clock);dragging=false;frame();state('Paused');timing();guide();
        end
    end
    function release()
        if isvalid(clock),stop(clock);delete(clock);end
    end
    function shutdown()
        if ~busy,delete(fig);end
    end
end


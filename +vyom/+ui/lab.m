function cleanup=lab(parent,root,S,tab,api)
% Integrate the frozen scene, schedule validator, analysis and publication APIs.
% Loaded, reference and draft objects never alias a selector's pending value.
cleanup=[];bg=[.065 .073 .09];fg=[.94 .96 .99];orange=[1 .47 .11];
clock=[];scene=[];overlay=[];at=0;epoch=[];u=struct();row=1;explain='';
if isempty(S.Sim)
    g=layout(parent,{42,105,38,38,38,38,38,'1x'},{'1x','1x'});
    h=label(g,'FLIGHT LABORATORY   /   Choose a source');wide(h,1);
    h=memo(g,{'Open a saved experiment for read-only playback. A new baseline requests JSBSim and may reuse an existing matching result.','Registered flights use their saved scenario and noise seed where available. Importing a navigation solution adds a display overlay only.','No computation starts until confirmation.'});wide(h,2);
    button(g,'Open Library','Choose a completed simulation, run, estimate or resilience ID.',@()api.go('Library','Active'));
    button(g,'Generate laboratory flight','Open scenario, noise, corruption and label inputs.',@fresh);
    label(g,'Registered replay span (s)');span=num(g,30,[5 300],'Requested length, limited by the recorded flight and scenario.');
    label(g,'Navigation overlay');choices={'None'};tips={'No estimator history imported.'};
    if ~isempty(S.ES)&&~S.Archive,choices{end+1}=S.ES;tips{end+1}='Project the selected estimation revision. Not a new solution.';end
    [~,id]=fileparts(S.ResDir);
    if startsWith(id,'EXP_')&&~S.Archive,choices{end+1}=id;tips{end+1}='Use the verified Block 11 handoff only.';end
    importID=drop(g,choices,'Overlay for viewing only.',tips);
    label(g,'Block 11 branch');whichBranch=drop(g,{'Default','IMUMAG','REF','IMUONLY','ALLHEALTHY'},'Only for Block 11 imports.', ...
        {'Use the backend default available handoff.','Inertial and magnetic aiding.','Reference branch.','Inertial only.','Healthy matched sensors.'});
    whichBranch.Enable=false;importID.ValueChangedFcn=@(~,~)sourceChanged();
    h=button(g,'Review registered replay','Create or reuse a baseline for the active run or imported navigation source.',@replay);h.Enable=~S.Archive;wide(h,7);return
end
fig=ancestor(parent,'figure');cache=getappdata(fig,'LabSource');
% This cache belongs to the current selection, never to a publication.
if isempty(cache)||~strcmp(cache.b.ID,S.Sim)||~isequal(cache.overlay,S.Overlay)
    b=simulation.LoadExperiment(S.Sim);v=simulation.VerifyExperiment(b.ID,'Fast');
    if ~isempty(S.Overlay),overlay=simulation.ImportNavigation(S.Overlay.ID,S.Overlay.Branch);assert(strcmp(overlay.RunID,b.Config.RunID),'Overlay and baseline differ.');b.Navigation=overlay;end
    catalog=simulation.DiscoverExperiments('all');
    cache=struct('b',b,'v',v,'overlay',S.Overlay,'catalog',catalog,'a',[]);
else
    b=cache.b;v=cache.v;catalog=cache.catalog;overlay=S.Overlay;
end
api.remember('Compatibility',v.Compatibility);
ids={b.ID};if ~isempty(b.Parent),ids={b.Parent,b.Root};end
for i=1:numel(catalog)
    c=catalog(i);
    if strcmp(c.Root,b.Root)&&~strcmp(c.ID,b.ID)&&isfield(c,'Config')&&c.Config.Selector==b.Config.Selector&&abs(c.Config.End-b.Config.End)<1e-9&&abs(c.Config.Dt-b.Config.Dt)<1e-9
        ids{end+1}=c.ID; %#ok<AGROW>
    end
end
ids=unique(ids,'stable');ref=S.Ref;if isempty(ref),ref=ids{1};end
assert(ismember(ref,ids),'Reference no longer available; reload the selected branch.');
if strcmp(ref,b.ID),a=b;elseif ~isempty(cache.a)&&strcmp(ref,cache.a.ID),a=cache.a;else,a=simulation.LoadExperiment(ref);end
cache.a=a;setappdata(fig,'LabSource',cache);times=b.Track.Time_s;trim=simulation.TrimInfo(b.Track);
loaded=vyom.ui.simName(b.ID);reference=vyom.ui.simName(a.ID);
[~,row]=min(abs(times-S.Time));canBranch=b.Eligible&&v.ScientificallyVerified&&~S.Archive;
g=layout(parent,{32,'1x'},{'1x'});top=layout(g,{'1x'},{86,'1x',105,96});
label(top,'Reference');tips=cell(size(ids));items=tips;
for i=1:numel(ids)
    role='Sibling / family';if strcmp(ids{i},b.ID),role='Self';elseif strcmp(ids{i},b.Parent),role='Parent';elseif strcmp(ids{i},b.Root),role='Root';end
    name=ids{i};match=find(strcmp({catalog.ID},ids{i}),1);
    if ~isempty(match)&&~isempty(catalog(match).RelPath),[~,name]=fileparts(catalog(match).RelPath);end
    items{i}=[role '   ' vyom.ui.simName(ids{i},name)];tips{i}=[ids{i} ' — ' role ' comparison only; loaded branch remains ' b.ID];
end
r=drop(top,items,'Compare loaded minus reference on common times.',tips);r.ItemsData=ids;r.Value=ref;r.ValueChangedFcn=@(~,~)changeRef();
button(top,'Lineage','Read exact ancestry, timing, validation and pending limitations.',@history);
button(top,'Library','Choose another loaded ID. Reference alone does not load it.',@()api.go('Library','Active'));
switch tab
    case 'Flight View',flight();
    case 'Analysis',analysis();
    otherwise,draft();
end
    function fresh()
        delete(parent.Children);vyom.ui.configure(parent,root,S,'Laboratory',api);
    end
    function sourceChanged()
        whichBranch.Value='Default';whichBranch.Enable=startsWith(importID.Value,'EXP_');
    end
    function replay()
        source=importID.Value;br=whichBranch.Value;if strcmp(br,'Default'),br='';end
        if strcmp(source,'None')&&isempty(S.Run),api.say('Select a registered run or handoff first.',true);return;end
        duration=span.Value;api.run('Registered replay',sprintf('%s\nOverlay: %s %s\nRequested span %.6g s',S.Run,source,br,duration),@create);
        function result=create()
            run=S.Run;result=struct();
            if ~strcmp(source,'None')
                n=simulation.ImportNavigation(source,br);run=n.RunID;result.Overlay=struct('ID',source,'Branch',br);
            end
            x=simulation.CreateExperiment(run,duration);result.Sim=x.ID;result.Run=run;
        end
    end
    function changeRef()
        try
            simulation.LoadExperiment(r.Value);api.remember('Ref',r.Value);api.go('Flight Laboratory',tab);
        catch err
            r.Value=ref;api.say(err.message,true);
        end
    end
    function text=details()
        parentID='None (root flight)';if ~isempty(b.Parent),parentID=vyom.ui.simName(b.Parent);end
        text={['LOADED  /  saved   ' loaded],['REFERENCE  /  compare only   ' reference],['Root   ' vyom.ui.simName(b.Root)],['Parent   ' parentID], ...
            [b.Config.Scenario '   /   ' b.Selection '   /   ' v.Compatibility],v.Why,sprintf('Seed   %.0f',b.Config.Seed), ...
            'Corruption: not recorded'};
        if isfield(b.Config,'Corruption')&&isstruct(b.Config.Corruption),text{end}=['Extra severity (%)   ' vyom.ui.describeFields(b.Config.Corruption)];end
        if ~isempty(overlay),text{end+1}=['Viewing overlay only   ' S.Overlay.ID];end
        for j=1:numel(b.Events)
            e=b.Events(j);actual='not recorded';if numel(b.Realized)>=j&&isfinite(b.Realized(j)),actual=sprintf('%.9g s',b.Realized(j));end
            unit='normalized';
            if startsWith(e.Kind,'Wind'),unit='m/s';
            elseif endsWith(e.Kind,'Loss'),unit='(binary; value ignored)';
            elseif strcmp(e.Kind,'GNSSIntermittent'),unit='drop probability';
            elseif strcmp(e.Kind,'GNSSCorruption'),unit='m per axis';
            elseif strcmp(e.Kind,'IMU'),unit='m/s² per axis';
            elseif strcmp(e.Kind,'Magnetometer'),unit='T per axis';
            end
            profile=e.Shape;
            if ~strcmp(profile,'step'),profile=sprintf('%s %.6g s',profile,e.Duration);end
            text{end+1}=sprintf('%s   request %.9g s   realized %s   %s   value %.7g %s',e.Kind,e.Start,actual,profile,e.Value,unit); %#ok<AGROW>
        end
        if ~isempty(b.Forecast)
            f=b.Forecast;text{end+1}=sprintf('Forecast origin %.9g s • forward source %.9g s • horizon %.4g s',f.Origin_s,f.SourceTime_s,f.Horizon_s);
            quality='unknown';
            if isfield(f,'DegradationStatus'),quality=char(f.DegradationStatus);end
            text{end+1}=['Forward source degradation: ' quality];
        end
        if ~isempty(b.MC) && isfield(b.Validation,'ValidTrials')
            text{end+1}=sprintf('Valid / requested pairs   %d / %d',b.Validation.ValidTrials,b.Validation.Attempted);
        end
        if api.research(),text{end+1}=jsonencode(b.Analysis);text{end+1}=b.Fingerprint;end
    end
    function history()
        idsText={['Loaded: ' b.ID],['Reference: ' a.ID],['Parent: ' b.Parent],['Root: ' b.Root]};
        uialert(fig,strjoin([details() idsText],newline),'Saved branch history','Icon','info');
    end
    function flight()
        p=layout(g,{'1x',35,36},{'1x',213});
        left=layout(p,{23,'1x','1x'},{'1.4x','1x'});left.RowSpacing=8;left.ColumnSpacing=10;
        u.ViewTitle=label(left,'');wide(u.ViewTitle,1);
        panes=gobjects(1,3);
        for k=1:3,panes(k)=layout(left,{'1x'},{'1x'});panes(k).Padding=0;end
        panes(1).Layout.Row=[2 3];panes(1).Layout.Column=1;
        u.Axes=axesFor(panes(1));u.Axes.Tag='Flight3D';
        u.Plan=axesFor(panes(2));u.Plan.Tag='FlightPlan';u.Profile=axesFor(panes(3));u.Profile.Tag='FlightHeight';
        side=layout(p,{31,30,30,30,30,25,25,25,25,25,25,32,32,32,32,164,135},{'1x'});side.Scrollable='on';
        u.Camera=drop(side,{'Full flight','Follow aircraft','Top view','Side view','Relative NED'},'Camera only; does not affect stored coordinates.', ...
            {'Fit complete paths in equal units.','Translate scene around selected aircraft; reference offset has opposite comparison sign.','Look down at plan geometry.','Vertical profile with unequal display scales.','Selected minus reference; estimator layers show estimate minus truth.'});
        u.Camera.Value=S.Camera;u.Camera.ValueChangedFcn=@(~,~)reset();
        u.PlanScale=drop(side,{'Plan: equal scale','Plan: independent (distorted)'},'Horizontal plan geometry.',{'Equal metres on both axes.','Fit each axis separately; angles are distorted.'});
        u.MarkerSize=drop(side,{'Aircraft: adaptive','Aircraft: compact','Aircraft: large'},'Display symbol only; not to physical scale.',{'Scale by visible extent.','Smaller aircraft symbol.','Enlarge the aircraft symbol.'});
        u.MarkerSize.ValueChangedFcn=@(~,~)render();u.PlanScale.ValueChangedFcn=@(~,~)render();
        scope=drop(side,{'All views','3D only','Plan only','Height only'},'Enlarge one view or restore the split layout.', ...
            {'See the aircraft and both projections.','Use the full canvas to rotate the aircraft.','Enlarge the map; equal scale preserves bearings.','Inspect Up versus time, not absolute altitude.'});
        scope.ValueChangedFcn=@(~,~)arrange();
        navBar=layout(side,{26},{'1x','1x','1x'});
        button(navBar,'3D +','Zoom towards the current target. Wheel also zooms.',@()adjust(1.3));
        button(navBar,'3D −','Widen the view without changing the target.',@()adjust(1/1.3));
        button(navBar,'Orbit','Rotate 15 degrees. Drag to rotate freely; Shift-drag to pan.',@()adjust(0));
        tags={'Reference','Selected','EKF','UKF','Forecast','After trim'};
        tips={'White solid: reference simulation, not measured flight.','Orange dashed: loaded branch. Identical physical paths overlap.','Green dashed: extended Kalman forward estimate, if executed.','Cyan dotted: unscented Kalman forward estimate, if executed.','Violet dash-dot: reduced forecast. Height shading is ±1 predicted standard deviation, not a safety limit.','Hide the verified reset and earlier initialization. No data are removed.'};
        swatches=[fg;orange;.36 .94 .69;.34 .84 1;.82 .68 1;fg];
        u.Layers=gobjects(1,6);
        available=[true ~strcmp(a.ID,b.ID) false false ~isempty(b.Forecast) trim.Verified];
        if ~isempty(b.Navigation),available(3:4)=[~isempty(b.Navigation.EKF.Time_s) ~isempty(b.Navigation.UKF.Time_s)];end
        for j=1:6
            ch=uicheckbox(side,'Text',tags{j},'Value',available(j),'Enable',available(j),'ValueChangedFcn',@(~,~)render());api.help(ch,tips{j},{});u.Layers(j)=ch;
            if available(j),ch.FontColor=swatches(j,:);end
        end
        button(side,'Fit / reset camera','Reset manual rotation and framing.',@reset);
        fitBar=layout(side,{28},{'1x','1x'});
        button(fitBar,'Fit all','Frame all enabled paths in Full flight mode.',@fitAll);
        focusEvent=button(fitBar,'Fit event','Follow the aircraft at the realized event time nearest the cursor.',@fitEvent);
        focusEvent.Enable=any(isfinite(b.Realized(:)));
        stepBar=layout(side,{28},{'1x','1x'});
        button(stepBar,'−0.1 s','Pause and step back to the closest recorded sample, respecting trim.',@()stepBy(-.1));
        button(stepBar,'+0.1 s','Pause and step forward to the closest recorded sample.',@()stepBy(.1));
        button(side,'Explain this graph','Explain offsets, profile, plan, layers and trim.',@describe);
        u.LegendPanel=uipanel(side,'BackgroundColor',bg,'BorderType','none');instrument=memo(side,details());
        u.Orange=orange;u.White=fg;u.Ink=bg;
        line=layout(p,{'1x'},{82,'1x',122});wide(line,2);label(line,'Seek (s)');
        slider=uislider(line,'Limits',[times(1) times(end)],'Value',times(row),'MajorTicks',[],'MinorTicks',[],'ValueChangedFcn',@(~,e)seek(e.Value));api.help(slider,'Seek to the nearest recorded time in seconds. Playback pauses.',{});
        u.Start=num(line,times(row),[times(1) times(end)],'Cursor (s) snaps to a real sample.');u.Start.ValueChangedFcn=@(~,e)seek(e.Value);
        bar=layout(p,{'1x'},{'1x','1x','1x','1x',86,'1x','1x','1x'});wide(bar,3);
        button(bar,'Play','Start from cursor or rewind at end.',@play);button(bar,'Pause','Stop the clock at the last shown sample.',@freeze);
        button(bar,'Resume','Continue from the recorded cursor.',@play);button(bar,'Restart','Rewind to the first sample and play.',@restart);
        rates={'0.25','0.5','1','2','5','10'};speed=drop(bar,rates,'Playback multiplier, not simulation step.',strcat(rates,{' × real time; rendering may skip frames.'}));speed.Value='1';speed.ValueChangedFcn=@(~,~)freeze();
        button(bar,'3D export','Export the current aircraft view.',@()exportView(u.Axes));button(bar,'Plan export','Save east/north plot.',@()exportView(u.Plan));button(bar,'Height export','Save height history.',@()exportView(u.Profile));
        d=simulation.CompareTrajectories(a.Track,b.Track);ctl=vyom.ui.flightCamera(u.Axes,@symbol);
        try
            if isstruct(S.View)
                u.MarkerSize.Value=S.View.Size;u.PlanScale.Value=S.View.Plan;scope.Value=S.View.Scope;
                for k=1:6,u.Layers(k).Value=available(k)&&S.View.Layers(k);end
            end
            render();
            if isstruct(S.View),ctl.restore(S.View.Pose);end
        catch err
            ctl.release();rethrow(err);
        end
        setappdata(parent,'Suspend',@suspend);setappdata(parent,'Resume',@resumeView);cleanup=@stopScene;
        function suspend()
            freeze();ctl.release();
            if ~isempty(clock)&&isvalid(clock),delete(clock);clock=[];end
            api.remember('View',struct('Pose',ctl.capture(),'Size',u.MarkerSize.Value,'Plan',u.PlanScale.Value,'Scope',scope.Value,'Layers',[u.Layers.Value]));api.remember('Camera',u.Camera.Value);
        end
        function resumeView(x)
            ctl.attach();if times(row)~=x,seek(x);end
        end
        function render()
            freeze();old=[];if ~isempty(scene),old=ctl.capture();end
            if ~any([u.Layers(1:5).Value]),u.Layers(1).Value=true;api.say('Keep at least one trajectory visible.',true);end
            if u.Layers(6).Value&&times(row)<trim.Time_s
                row=find(times>=trim.Time_s,1);
            end
            slider.Value=times(row);u.Start.Value=times(row);
            slider.Limits=[times(firstRow()) times(end)];u.Start.Limits=slider.Limits;
            u.Plan.Visible='on';
            scene=simulation.LabScene(u,b,a,d,times(row));
            % A symbolic wing may extend beyond an endpoint even though its centre is in bounds.
            for mesh=scene.Planes(isgraphics(scene.Planes))
                set(findall(mesh,'-property','Clipping'),'Clipping','off');
                if strcmp(u.Camera.Value,'Side view')
                    wrapper=hgtransform('Parent',mesh.Parent,'Tag','SymbolAspect');mesh.Parent=wrapper;
                    if all(isgraphics(scene.Planes))&&isequal(mesh,scene.Planes(1))
                        % The larger opaque body would hide a coincident branch.
                        % Blend the reference, never offset either translation.
                        set(findall(mesh,'-property','FaceAlpha'),'FaceAlpha',.35);
                    end
                end
            end
            if trim.Verified&&~u.Layers(6).Value,breakReset();end
            disableDefaultInteractivity(u.Axes);u.Axes.Toolbar.Visible='off';
            for ax=[u.Plan u.Profile],enableDefaultInteractivity(ax);ax.Toolbar.Visible='off';end
            title(u.Plan,'Plan · equal scale','FontSize',11,'Color',fg);
            if contains(u.PlanScale.Value,'independent'),title(u.Plan,'Plan · distorted scale','Color',fg);end
            title(u.Profile,'Height · local Up','FontSize',11,'Color',fg);
            if strcmp(u.Camera.Value,'Relative NED'),title(u.Profile,'Height · Δ Up','Color',fg);end
            arrange();
            if ~isempty(old),ctl.restore(old);else,fitBox();end
            show(row);
        end
        function reset()
            scene=[];u.Axes.UserData=[];
            set(u.Axes,'CameraPositionMode','auto','CameraTargetMode','auto','CameraUpVectorMode','auto','CameraViewAngleMode','auto','PlotBoxAspectRatioMode','auto');render();
        end
        function fitAll(),u.Camera.Value='Full flight';reset();end
        function fitEvent()
            active=b.Realized(isfinite(b.Realized));[~,nearest]=min(abs(active-times(row)));
            u.Camera.Value='Follow aircraft';reset();seek(active(nearest));
        end
        function adjust(factor)
            if factor==0,ctl.orbit([15 0]);else,ctl.magnify(factor);end
        end
        function fitBox()
            % Project the actual box into this viewport, not the wide legacy viewport.
            ax=u.Axes;if strcmp(u.Camera.Value,'Side view'),return;end
            ray=ax.CameraTarget-ax.CameraPosition;right=cross(ray,ax.CameraUpVector);updir=cross(right,ray);
            if norm(right)==0,return;end
            half=[diff(ax.XLim) diff(ax.YLim) diff(ax.ZLim)]/2;
            aspect=max(.65,min(1,ax.InnerPosition(3)/max(1,ax.InnerPosition(4))));
            height=max(abs(updir)*half'/norm(updir),abs(right)*half'/(aspect*norm(right)));
            ax.CameraViewAngle=2*atand(1.23*height/norm(ray));
        end
        function arrange()
            whichView=find(strcmp(scope.Items,scope.Value))-1;
            if whichView==0
                panes(1).Layout.Column=1;panes(1).Layout.Row=[2 3];
                panes(2).Layout.Column=2;panes(2).Layout.Row=2;panes(3).Layout.Column=2;panes(3).Layout.Row=3;
            else
                focus=panes(whichView);focus.Layout.Column=[1 2];focus.Layout.Row=[2 3];
            end
            for ai=1:3,panes(ai).Visible=whichView==0||whichView==ai;end
            drawnow nocallbacks;symbol();
        end
        function symbol(freshPose)
            if isempty(scene),return;end
            ax=u.Axes;ratio=ax.DataAspectRatio(:);
            span=2*norm((ax.CameraPosition-ax.CameraTarget)./ratio')*tand(ax.CameraViewAngle/2);
            fractions=[.26 .15 .39];if ~strcmp(u.Camera.Value,'Follow aircraft'),fractions=[.16 .09 .24];end
            sideView=strcmp(u.Camera.Value,'Side view');
            if sideView
                % Size by the smaller viewport dimension. The body is only
                % 7 m long in the glyph, versus its 10.76 m wing span.
                pixels=min(ax.InnerPosition(3:4));
                fractions=min([.52 .31 .69], [145 90 200]/max(1,pixels))*pixels/max(1,ax.InnerPosition(4));
            end
            sizeFactor=fractions(strcmp(u.MarkerSize.Value,u.MarkerSize.Items));
            % Undo nonuniform side-view scaling only on the glyph. Preserve
            % the translation and body attitude on every camera update.
            for piIndex=find(isgraphics(scene.Planes))
                plane=scene.Planes(piIndex);matrix=plane.Matrix;rot=matrix(1:3,1:3);
                rot=rot./max(vecnorm(rot,2,2),eps);
                factor=1;if piIndex==1&&all(isgraphics(scene.Planes)),factor=1.28;end
                scale=span*sizeFactor*factor/10.76;
                if sideView
                    % MATLAB hgtransform rejects shear. Apply anisotropic
                    % scale in an outer node *after* the rigid body rotation.
                    group=plane.Parent;point=matrix(1:3,4);
                    % Zero is a valid position, especially at the origin. Only
                    % reuse the previous translation on camera-only changes.
                    if nargin==0||~freshPose,point=group.Matrix(1:3,4);end
                    group.Matrix=[diag(ratio*scale) point;0 0 0 1];
                    plane.Matrix=[rot zeros(3,1);0 0 0 1];
                else
                    matrix(1:3,1:3)=rot*(ratio(1)*scale);plane.Matrix=matrix;
                end
            end
        end
        function breakReset()
            % Use the first post-reset index, not the tick following it. Keep both endpoints.
            ix=find(times>=trim.Time_s-1e-8,1);
            for trace=reshape(findall([u.Axes u.Plan u.Profile],'Type','line'),1,[])
                if numel(trace.XData)~=numel(times)||isempty(ix)||ix<=1,continue;end
                for prop={'XData','YData','ZData'}
                    values=trace.(prop{1});if isempty(values),continue;end
                    trace.(prop{1})=[values(1:ix-1) NaN values(ix:end)];
                end
            end
        end
        function describe()
            text={'1  Shows   East, north and up (m), horizontal path and local height over time.', ...
                '2  Read   Follow subtracts the selected position. Relative subtracts the reference. Orange diamonds mark realized changes. Shading shows ±1 forecast standard deviation.', ...
                sprintf('3  Recorded result   %s at %.6g s. Compare with %s. Isolate overlapping traces with the layer controls.',loaded,times(row),reference), ...
                '4  Limits   Aircraft are symbolic, not to scale. The larger outline is the reference when both are shown. Side and independent plan scales can distort angles. Initialization through 3 s; a trim break is not a maneuver.', ...
                'Drag to orbit, Shift-drag to pan, wheel to zoom.'};
            uialert(ancestor(p,'figure'),strjoin(text,newline),'Reading the flight','Icon','info');
        end
        function show(index)
            row=index;scene.Update(row);symbol(true);slider.Value=times(row);u.Start.Value=times(row);api.remember('Time',times(row));
            msg=regexprep(u.ViewTitle.Text,'display symbol \(not physical scale, [^)]*\)','symbolic aircraft');
            u.ViewTitle.Tooltip=[loaded ' / ' msg ' • Not to scale. Larger symbol: reference.'];u.ViewTitle.Text=msg;
            tr=b.Track;instrument.Value={sprintf('%.3f / %.3f s',times(row),times(end)),sprintf('MSL %.3f m',tr.Anchor.Altitude_m-tr.P(row,3)), ...
                sprintf('Ground %.3f m/s',hypot(tr.V(row,1),tr.V(row,2))),sprintf('Roll / pitch / yaw (°)\n%.1f   %.1f   %.1f',rad2deg(tr.Euler(row,:))),v.Compatibility};
        end
        function freeze(),if ~isempty(clock)&&isvalid(clock)&&strcmp(clock.Running,'on'),stop(clock);end,end
        function idx=firstRow()
            idx=1;if u.Layers(6).Value,idx=find(times>=trim.Time_s,1);end
        end
        function play()
            freeze();if row==numel(times),show(firstRow());end
            % Leave the R2024b event queue idle between rendered frames.
            % The cursor follows elapsed time, never the number of callbacks.
            if isempty(clock)||~isvalid(clock),clock=timer('Name','VYOMAYAN playback','ExecutionMode','fixedSpacing','Period',.11,'TimerFcn',@tick);end
            at=times(row);epoch=tic;start(clock);
        end
        function restart(),seek(times(firstRow()));play();end
        function stepBy(offset),seek(times(row)+offset);end
        function seek(x),freeze();[~,idx]=min(abs(times-x));show(max(idx,firstRow()));end
        function tick(varargin)
            if ~isvalid(parent)||strcmp(parent.Visible,'off')||isempty(clock)||~isvalid(clock)||strcmp(clock.Running,'off'),return;end
            try
                target=at+toc(epoch)*str2double(speed.Value);idx=find(times<=target,1,'last');if idx~=row,show(idx);end
                if row==numel(times),freeze();end
            catch err
                freeze();api.say(err.message,true);
            end
        end
        function stopScene()
            if isvalid(u.Axes)&&strcmp(parent.Visible,'on'),suspend();else,ctl.release();end
            if ~isempty(clock)&&isvalid(clock),stop(clock);delete(clock);end
        end
    end
    function draft()
        prediction=strcmp(tab,'Prediction');p=layout(g,{'1x'},{'1.25x','1x'});
        fields=layout(p,repmat({32},1,17),{149,'1x'});fields.Scrollable='on';
        side=layout(p,{'1x',106,40},{'1x'});memo(side,details());budget=memo(side,{'Use a recorded time.'});
        modes={'Physical What-If','Navigation What-If','Combined Experiment'};
        tips={'Change open-loop JSBSim controls or wind.','Modify measurements; no new physical command.','Physical and sensor edits start together; branch again for sequential events.'};
        if prediction,modes={'Future Prediction'};tips={'One forward estimate. Constant-turn model, not JSBSim. No future measurements or smoothing.'};end
        label(fields,'Mode');u.Mode=drop(fields,modes,'Choose the calculation.',tips);
        label(fields,'Cursor (s)');u.Start=num(fields,times(row),[times(1) times(end)],'Nearest actual sample; edits require at least 3 s.');
        label(fields,'Command / wind');u.Kind=drop(fields,simulation.Channels(),'Add to the scheduled input.', ...
            {'Aileron: normalized input that primarily rolls the aircraft about its nose-to-tail axis. Not a bank angle.','Elevator: normalized input that primarily pitches the nose. It does not set altitude.','Rudder: normalized input that primarily yaws the nose. It does not set ground track.','Throttle: add to the scheduled power command (result 0–1), not a target speed.','Add wind velocity toward north (m/s), not wind from north.','Add wind velocity toward east (m/s), not wind from east.','Add downward wind velocity (m/s); negative means an updraft.'});
        label(fields,'Shape');u.Shape=drop(fields,{'window','step','ramp'},'Command time profile.',{'Apply then remove the increment.','Sustain from start; no physical duration.','Increase to full increment over the duration.'});
        deltaLabel=label(fields,'Change');u.Delta=num(fields,.005,[-Inf Inf],'Signed increment. Normalized controls are not angles. Wind uses m/s.');
        label(fields,'Sensor window');u.Sensor=drop(fields,{'GNSSLoss','GNSSPositionLoss','GNSSVelocityLoss','GNSSIntermittent','GNSSCorruption','IMU','Magnetometer'},'Sensor changes use the sensor clock.', ...
            {'Suppress position and velocity updates.','Suppress GNSS position only.','Suppress GNSS velocity only.','Seeded dropout probability 0–1.','Constant position bias in metres on each NED axis.','Equal body accelerometer offset on each axis (m/s²).','Equal body magnetic bias on each axis (tesla).'});
        biasLabel=label(fields,'Magnitude');u.Bias=num(fields,1,[-Inf Inf],'Ignored for binary loss. Units and meaning depend on the selected sensor event.');
        label(fields,'Duration (s)');u.Duration=num(fields,1,[0 300],'Window or ramp duration; both edits share this duration in combined mode except physical steps.');
        label(fields,'Reconstruction');u.Estimator=uidropdown(fields);
        label(fields,'Horizon (s)');u.Horizon=num(fields,2,[.1 5],'Interface limit 0.1–5 seconds within remaining recorded ticks; usable causal estimate required.');
        label(fields,'Paired trials');u.Trials=drop(fields,{'0','20','100','500'},'Empirical pointwise uncertainty, not a safety bound.',{'No ensemble.','20 exploratory pairs.','100 pairs, slower.','500 pairs; potentially long execution.'});
        label(fields,'Wind ± (m/s)');wind=num(fields,1,[eps 5],'S1 physical ensemble: uniform east-wind half-width in m/s.');
        label(fields,'Control gain ±');gain=num(fields,.05,[eps 1-eps],'S1 physical ensemble: fractional gain uncertainty, not percent.');
        submit=button(side,'Review branch','Validate request using the frozen schedule and timing rules.',@compute);
        if ~prediction
            label(fields,'Preview Δ (norm.)');
            localStep=num(fields,.001,[-.001 .001],'Separate normalized aileron step at 20 s for 5 s. Fitted offline, not a forecast or new branch.');
            previewButton=button(fields,'Review local aileron preview','Clean S1 root, 0.01 s grid through 25 s. Uses only Preview Δ, not the branch draft.',@reviewPreview);
            wide(previewButton,15);
            localStep.Enable=canBranch&&isempty(b.Parent)&&isempty(b.Events)&&b.Config.Selector==1&&b.Config.Dt==.01&&times(end)>=25-1e-8;
            previewButton.Enable=localStep.Enable;
        end
        for x={'Mode','Start','Shape','Trials','Delta','Duration','Bias','Estimator','Horizon'},u.(x{1}).ValueChangedFcn=@(~,~)update();end
        u.Kind.ValueChangedFcn=@(~,~)defaults(true);u.Sensor.ValueChangedFcn=@(~,~)defaults(false);update();
        setappdata(parent,'Resume',@resumeDraft);
        function resumeDraft(x),if u.Start.Value~=x,u.Start.Value=x;update();end,end
        function defaults(isCommand)
            if isCommand
                delta=[.005 .002 .003 .01 .2 1 .2];u.Delta.Value=delta(strcmp(u.Kind.Items,u.Kind.Value));
            else
                mag=[1 1 1 .5 2 .1 1e-6];u.Bias.Value=mag(strcmp(u.Sensor.Items,u.Sensor.Value));
            end
            update();
        end
        function reviewPreview()
            step=localStep.Value;
            api.run('Local response preview',sprintf('Root %s\nAileron Δ %+.7g normalized, 20–25 s. Other draft fields are not used.\nOffline fit using future simulated motion, not a causal forecast.',loaded,step),@fitResponse);
            function result=fitResponse()
                model=simulation.LocalResponse(b.ID,'Aileron',20,5);
                change=simulation.Preview(model,step)-model.Nominal;
                names={'North','East','Down'};
                d.Title='Local aileron response relative to nominal cruise';d.Unit='Position change (m)';
                d.Note=sprintf('%s • normalized step %+.7g. Positive means north, east or down relative to nominal. Approximate offline fit, not saved truth or causal prediction. Relative derivative change %.4g.',loaded,step,model.RelativeChange);
                for axisIndex=1:3
                    d.Series(axisIndex)=struct('Name',names{axisIndex},'X',model.Time_s,'Y',change(:,axisIndex));
                end
                result=struct('Source',b.ID,'Preview',d);
            end
        end
        function update()
            [~,row]=min(abs(times-u.Start.Value));u.Start.Value=times(row);api.remember('Time',times(row));
            physical=ismember(u.Mode.Value,{'Physical What-If','Combined Experiment'});nav=ismember(u.Mode.Value,{'Navigation What-If','Combined Experiment'});
            u.Kind.Enable=physical;u.Shape.Enable=physical;u.Delta.Enable=physical;u.Sensor.Enable=nav;u.Bias.Enable=nav&&~endsWith(u.Sensor.Value,'Loss');
            u.Duration.Enable=nav||(physical&&~strcmp(u.Shape.Value,'step'));u.Horizon.Enable=prediction;
            deltaLabel.Text='Change (norm.)';if startsWith(u.Kind.Value,'Wind'),deltaLabel.Text='Wind Δ (m/s)';end
            labels={'Binary loss','Binary loss','Binary loss','Drop probability','NED bias (m)','Accel (m/s²)','Bias (T)'};biasLabel.Text=labels{strcmp(u.Sensor.Items,u.Sensor.Value)};
            choices={'None','EKF','UKF','Both'};descs={'Physical truth only.','Forward extended Kalman filter.','Forward unscented Kalman filter.','Run both independent filter chains.'};
            idx=1:4;if prediction,idx=2:3;elseif nav||any(~ismember({b.Events.Kind},simulation.Channels())),idx=2:4;end
            old=u.Estimator.Value;u.Estimator.Items=choices(idx);if ismember(old,u.Estimator.Items),u.Estimator.Value=old;end
            api.help(u.Estimator,'Select computed estimates, not display layers.',descs(idx));
            mc=physical&&~nav&&b.Config.Selector==1&&isempty(b.Events)&&~startsWith(u.Kind.Value,'Wind');u.Trials.Enable=mc||prediction;
            if ~mc&&~prediction,u.Trials.Value='0';end
            wind.Enable=mc&&~strcmp(u.Trials.Value,'0');gain.Enable=wind.Enable;
            bounds=simulation.LabTiming(u,b,row);submit.Enable=canBranch&&bounds.Room&&times(row)>=3-1e-8;
            txt=sprintf('Remaining %.5g s. Choose 3 s or later.',bounds.Remaining);
            if ~isempty(bounds.Field),txt=sprintf('%s %s: %.5g to %.5g s.',txt,bounds.Field,bounds.Minimum,bounds.Maximum);end
            if ~canBranch,txt=['Playback only. ' v.Why];elseif ~bounds.Room,txt='Move earlier: insufficient recorded ticks.';end
            if prediction,txt=[txt ' One forward EKF or UKF only. 5 s GUI cap; underlying API up to 30 s. No future fixes or smoothing.'];else,txt=[txt ' Physical pairs require a single S1 control edit. Separate preview requires clean S1 root through 25 s.'];end
            if prediction
                fields.RowHeight={32,32,0,0,0,0,0,0,32,32,32,0,0,0,0,0,0};
                for child=reshape(fields.Children,1,[])
                    child.Visible=ismember(child.Layout.Row,[1 2 9 10 11]);
                end
            end
            pending=sprintf('NEW REQUEST · not computed · %.6g s · %s',times(row),u.Estimator.Value);
            if prediction,pending=sprintf('%s · horizon %.4g s',pending,u.Horizon.Value);end
            if physical
                unit='normalized';if startsWith(u.Kind.Value,'Wind'),unit='m/s';end
                pending=sprintf('%s · %s %+.5g %s (%s)',pending,u.Kind.Value,u.Delta.Value,unit,u.Shape.Value);
            end
            if nav
                pending=[pending ' · ' u.Sensor.Value];
                if ~endsWith(u.Sensor.Value,'Loss'),pending=sprintf('%s %s %.5g',pending,biasLabel.Text,u.Bias.Value);end
            end
            if nav||(physical&&~strcmp(u.Shape.Value,'step')),pending=sprintf('%s · window/ramp %.5g s',pending,u.Duration.Value);end
            budget.Value={pending;txt};
        end
        function compute()
            try
                [ev,sel,an]=simulation.LabControls(u,b,times(row));
                if ~prediction&&~strcmp(u.Trials.Value,'0'),an=struct('Count',str2double(u.Trials.Value),'WindHalfWidth',wind.Value,'GainHalfWidth',gain.Value);end
                summary=struct('Loaded',b.ID,'ReferenceOnly',a.ID,'Added',ev,'Selection',sel,'Analysis',an);
                review={['Selected flight / parent   ' loaded],['Comparison only   ' reference],['Reconstruction   ' sel]};
                for eventIndex=1:numel(ev)
                    e=ev(eventIndex);entry=sprintf('%s   /   %s at %.9g s',e.Kind,e.Shape,e.Start);
                    if ~strcmp(e.Shape,'step'),entry=sprintf('%s for %.9g s',entry,e.Duration);end
                    if ~endsWith(e.Kind,'Loss')
                        unit='normalized';if startsWith(e.Kind,'Wind'),unit='m/s';elseif ~ismember(e.Kind,simulation.Channels()),unit=biasLabel.Text;end
                        entry=sprintf('%s   •   %+.9g %s',entry,e.Value,unit);
                    end
                    review{end+1}=entry; %#ok<AGROW>
                end
                if prediction
                    review{end+1}=sprintf('Output: forecast branch from %.9g s for %.9g s • one forward estimate, no future fixes or smoothing.',an.Origin,an.Horizon);
                else
                    review{end+1}='Output: a separate branch. Requested timing shown; check realized sample times in Lineage after execution.';
                end
                if isfield(an,'Count')&&an.Count>0,review{end+1}=sprintf('Uncertainty: %d paired trials • pointwise bounds only.',an.Count);end
                if isfield(an,'WindHalfWidth'),review{end+1}=sprintf('East wind ±%.6g m/s • gain ±%.6g (fraction)',an.WindHalfWidth,an.GainHalfWidth);end
                if api.research(),review{end+1}=jsonencode(summary,'PrettyPrint',true);end
                api.run(u.Mode.Value,strjoin(review,newline),@publish);
            catch err
                api.say(err.message,true);
            end
            function result=publish()
                check=simulation.VerifyExperiment(b.ID,'Fast');assert(check.ScientificallyVerified&&~strcmp(check.Scope,'archive')&&strcmp(check.Path,v.Path),'Source compatibility changed. Reload from Library.');
                child=simulation.RunBranch(b.ID,ev,sel,an);assert(strcmp(child.Parent,b.ID),'Inconsistent branch parent.');result=struct('Sim',child.ID,'Time',times(row),'Ref',b.ID,'Camera',S.Camera);
            end
        end
    end
    function analysis()
        p=layout(g,{32,'1x',31,34,75},{'1x'});line=layout(p,{'1x'},{'1x',162,112});
        [metrics,tips]=vyom.ui.metrics();pick=drop(line,metrics,'Choose a saved comparison or diagnostic.',tips);
        zoomMode=drop(line,{'Zoom: combined','Zoom: horizontal','Zoom: vertical'},'Set the axes affected by wheel zoom and drag pan.', ...
            {'Change both chart scales together.','Change only the horizontal scale, often time.','Inspect small vertical differences without changing the horizontal range.'});
        zoomMode.ValueChangedFcn=@(~,~)interactions();
        cut=uicheckbox(line,'Text','After trim','Enable',trim.Verified,'Value',trim.Verified);api.help(cut,'Exclude the verified trim reset and initial samples.',{});
        ax=axesFor(p);cursor=[];timeline=layout(p,{26},{110,'1x',104});label(timeline,'Flight time (s)');
        seekBar=uislider(timeline,'Limits',[times(1) times(end)],'Value',times(row),'MajorTicks',[],'MinorTicks',[],'ValueChangedFcn',@(~,e)point(e.Value));
        api.help(seekBar,'Seek a recorded flight sample. The vertical cursor disappears outside the chart interval. Zoom is unchanged.',{});
        stamp=num(timeline,times(row),seekBar.Limits,'Shared time in seconds. Indexed plots have no time cursor.');stamp.ValueChangedFcn=@(~,e)point(e.Value);
        tools=vyom.ui.graphTools(p,ax,api,@currentExplanation,@paint,@scaleChart);caption=memo(p,{'Select a comparison.'});
        tools.ColumnWidth=[tools.ColumnWidth {106}];layers=drop(tools,{'MC layers','Paths','Mean','Bounds'},'Toggle a Monte Carlo layer.',{'Individual visibility for empirical results.','Toggle the sampled paths (up to 50 shown).','Toggle the pointwise sample mean.','Toggle pointwise 95% empirical bounds, not a simultaneous band.'});
        layers.ValueChangedFcn=@(~,~)toggleMC();setappdata(parent,'Resume',@point);
        pick.ValueChangedFcn=@(~,~)paint();cut.ValueChangedFcn=@(~,~)paint();paint();
        function point(value)
            [~,row]=min(abs(times-value));stamp.Value=times(row);seekBar.Value=times(row);api.remember('Time',times(row));
            if ~isempty(cursor)&&isgraphics(cursor),cursor.Value=times(row);end
        end
        function description=currentExplanation(),description=explain;end
        function toggleMC()
            switch layers.Value
                case 'Paths',objects=findall(ax,'Type','line','HandleVisibility','off');
                case 'Mean',objects=findall(ax,'Type','line','-regexp','DisplayName','^Mean ');
                case 'Bounds',objects=findall(ax,'Type','patch','-regexp','DisplayName','^95% ');
                otherwise,return
            end
            if ~isempty(objects),set(objects,'Visible',~strcmp(objects(1).Visible,'on'));end
            layers.Value='MC layers';
        end
        function scaleChart(factor)
            if ~strcmp(zoomMode.Value,'Zoom: vertical'),x=ax.XLim;ax.XLim=mean(x)+(x-mean(x))/factor;end
            if ~strcmp(zoomMode.Value,'Zoom: horizontal'),y=ax.YLim;ax.YLim=mean(y)+(y-mean(y))/factor;end
        end
        function paint()
            try
                [note,onClock]=simulation.PlotAnalysis(ax,b,a,pick.Value,cut.Value,[]);
                ax.Tag='LabAnalysis'; % PlotAnalysis resets axes properties on every selection.
                title(ax,[pick.Value '   /   ' strtok(loaded) ' vs ' strtok(reference)],'Color','w','Interpreter','none');
                layers.Enable=startsWith(pick.Value,'Monte Carlo')&&~isempty(b.MC);
                if onClock&&trim.Verified&&~cut.Value
                    for curve=reshape(findobj(ax,'Type','line'),1,[])
                        xx=curve.XData;yy=curve.YData;q=find(xx>=trim.Time_s,1);
                        if ~isempty(q)&&q>1&&numel(xx)==numel(yy),curve.XData=[xx(1:q-1) NaN xx(q:end)];curve.YData=[yy(1:q-1) NaN yy(q:end)];end
                    end
                end
                key='';
                if ~isempty(ax.Legend)&&isvalid(ax.Legend)
                    if ~api.research()&&startsWith(pick.Value,'Forecast versus flight')
                        ax.Legend.String=strrep(strrep(ax.Legend.String,'Realized ','Actual '),'Causal ','Predicted ');
                    end
                    key=strjoin(ax.Legend.String,' / ');ax.Legend.ItemHitFcn=@(~,e)toggle(e.Peer);
                end
                if ismember(pick.Value,{'Forecast versus flight','Monte Carlo'})
                    colors=[1 .52 .2;.32 .85 1;.78 .66 1];comp={'North','East','Down'};
                    for ci=1:3
                        for curve=reshape(findobj(ax,'Type','line'),1,[])
                            if endsWith(curve.DisplayName,[' ' comp{ci}])||endsWith(curve.DisplayName,[' ' comp{ci}(1)]),curve.Color=colors(ci,:);end
                        end
                        set(findobj(ax,'Type','patch','DisplayName',['95% ' comp{ci}]),'FaceColor',colors(ci,:));
                    end
                end
                if startsWith(pick.Value,'Forecast')&&~isempty(b.Forecast)
                    f=b.Forecast;note=sprintf('Origin %.9g s • horizon %.9g s • endpoint error %.6g m. Actual simulated flight vs predicted flight. %s',f.Origin_s,f.Horizon_s,f.Error_m(end),note);
                end
                if layers.Enable&&isfield(b.Validation,'ValidTrials'),note=sprintf('%d / %d valid • pointwise 95%% empirical bounds. %s',b.Validation.ValidTrials,b.Validation.Attempted,note);end
                explain=sprintf('1  Shows   %s • %s\n2  Read   %s\n3  Recorded result   %s\n4  Limits   Compare common valid times only. No simultaneous coverage claim. Use legend keys to isolate layers.',pick.Value,tips{strcmp(metrics,pick.Value)},key,note);
                caption.Value=splitlines(string(explain));
                % Lock both dimensions before changing either; automatic Y would refit to a narrower X interval.
                drawnow nocallbacks;axis(ax,'manual');cursor=[];seekBar.Enable=onClock;stamp.Enable=onClock;
                if onClock,cursor=xline(ax,times(row),'--','Color',[.42 .87 .77],'HandleVisibility','off');end
                interactions();
            catch err
                cla(ax);explain=err.message;caption.Value={explain};api.say(explain,true);
            end
        end
        function interactions()
            dims={'xy','x','y'};dim=dims{strcmp(zoomMode.Items,zoomMode.Value)};
            ax.Interactions=[zoomInteraction('Dimensions',dim) panInteraction('Dimensions',dim) dataTipInteraction];
        end
    end
    function toggle(h),h.Visible=~strcmp(h.Visible,'on');end
    function exportView(ax)
        [f,path]=uiputfile('*.png','Export scene');if isequal(f,0),return;end
        dst=char(java.io.File(fullfile(path,f)).getCanonicalPath());
        assert(~startsWith(lower(dst),lower([fileparts(root) filesep]))&&~startsWith(lower(dst),lower(simulation.SafePath('model')))&&~isfile(dst),'Use a new file outside engineering and simulator storage.');exportgraphics(ax,dst,'BackgroundColor',bg);api.say(['Exported ' dst]);
    end
    function h=axesFor(p),h=uiaxes(p,'Color',bg,'XColor',fg,'YColor',fg,'ZColor',fg,'FontSize',11);end
    function h=label(p,s),h=uilabel(p,'Text',s,'FontColor',fg);end
    function h=memo(p,s),h=uitextarea(p,'Value',s,'Editable','off');api.help(h,'Current saved identity, timing, flight readings or relevant limits. Copy text to inspect.',{});end
    function wide(h,k),h.Layout.Row=k;h.Layout.Column=[1 2];end
    function h=button(p,s,tip,fn),h=uibutton(p,'Text',s,'ButtonPushedFcn',@(~,~)safe(fn));api.help(h,tip,{});end
    function safe(fn)
        try
            fn();
        catch err
            api.say(err.message,true);
        end
    end
    function h=num(p,x,lim,tip),h=uieditfield(p,'numeric','Value',x,'Limits',lim);api.help(h,tip,{});end
    function h=drop(p,items,tip,opts),h=uidropdown(p,'Items',items);api.help(h,tip,opts);end
    function h=layout(p,rows,cols),h=uigridlayout(p,[numel(rows) numel(cols)],'RowHeight',rows,'ColumnWidth',cols,'BackgroundColor',bg,'Padding',[3 2 3 2],'RowSpacing',5,'ColumnSpacing',6);end
end

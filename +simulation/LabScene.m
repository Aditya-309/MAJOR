function scene=LabScene(u,b,a,d,at)
%LABSCENE Cache simultaneous display samples; solver arrays are never altered.
ax=u.Axes;plan=u.Plan;prof=u.Profile;orange=u.Orange;white=u.White;
for h=[ax plan prof]
    legend(h,'off');cla(h);hold(h,'on');grid(h,'on');axis(h,'auto');
end
% cla leaves the hidden launch/event markers from previous camera modes.
% Presentational-only file: excluded from the scientific fingerprint.
delete(findall(ax,'Type','line','HandleVisibility','off'));
T=b.Track;t=T.Time_s;alt=~strcmp(a.ID,b.ID);cam=u.Camera.Value;
relative=strcmp(cam,'Relative NED');follow=strcmp(cam,'Follow aircraft');
after=u.Layers(6).Value;info=simulation.TrimInfo(T);show=[u.Layers.Value];
showPlan=strcmp(u.Plan.Visible,'on'); % hidden plan never draws (no bleed)
cut=0;if after,if info.Verified,cut=info.Time_s;else,cut=3;end,end
map=[0 1 0;1 0 0;0 0 -1];
[ok,ia]=ismember(round(t,8),round(a.Track.Time_s,8));
ref=nan(numel(t),3);ref(ok,:)=a.Track.P(ia(ok),:);
assert(all(abs(t(ok)-a.Track.Time_s(ia(ok)))<1e-8));
xyz=T.P*map';origin=ref*map';
if relative,xyz=xyz-origin;origin=origin*0;end
lay=zeros(0,3); % plotted estimator/forecast points join automatic camera fitting
colors=[white;orange;.36 .94 .69;.34 .84 1;.82 .68 1];
if show(1),layer(t,origin,1,'-','Reference',3);end
if alt && show(2),layer(t,xyz,2,'--','Selected',1.9);end
if ~isempty(b.Navigation)
    filters={'EKF','UKF'};styles={'--',':'};
    for i=1:2
        s=b.Navigation.(filters{i});
        if show(i+2) && ~isempty(s.Time_s)
            p=simulation.DisplayNavigation(s.State(:,1:3),b.Navigation.Anchor,T.Anchor);
            if relative
                % Estimation error: estimate minus truth evaluated at the
                % estimate's own timestamps. Retrospective display and scoring
                % only; never an input to the causal forecast. Stored data and
                % numerical values are unchanged.
                pt=interp1(t,T.P,s.Time_s,'linear',nan);
                err=p-pt;err(~all(isfinite(err),2),:)=nan;
                layer(s.Time_s,err*map',i+2,styles{i},[filters{i} ' − truth'],1.6);
            else
                layer(s.Time_s,p*map',i+2,styles{i},filters{i},1.6);
            end
        end
    end
    if ~isempty(b.Forecast) && show(5)
        f=b.Forecast;p=simulation.DisplayNavigation(f.P,b.Navigation.Anchor,T.Anchor)*map';
        if relative
            ft=f.Time_s(:);pt=interp1(t,T.P,ft,'linear',nan);
            err=simulation.DisplayNavigation(f.P,b.Navigation.Anchor,T.Anchor)-pt;
            err(~all(isfinite(err),2),:)=nan;
            layer(ft,err*map',5,'-.','Forecast − realized truth',2);
        else
            layer(f.Time_s,p,5,'-.','Forecast',2);
            sd=sqrt(reshape(f.Cov(3,3,:),[],1));ft=f.Time_s(:);z=p(:,3);
            fill(prof,[ft;flipud(ft)],[z-sd;flipud(z+sd)],colors(5,:),'FaceAlpha',.23,'EdgeColor','none');
        end
    end
end
if ~after
    plot3(ax,0,0,0,'s','Color',white,'MarkerSize',6,'HandleVisibility','off');
    xregion(prof,0,3,'FaceColor',orange,'FaceAlpha',.15);
end
if info.Verified
    xline(prof,info.Time_s,':','Trim reset','Color',orange,'LabelOrientation','horizontal','LabelHorizontalAlignment','left');
end
for k=1:numel(b.Events)
    [~,j]=min(abs(t-b.Realized(k)));
    if t(j)<cut,continue;end
    p=xyz(j,:);plot3(ax,p(1),p(2),p(3),'d','MarkerFaceColor',orange,'Color','w','HandleVisibility','off');
    xline(prof,t(j),':','Color',orange);
end
% Uncomputed request marker: hollow grey — explicitly distinct from the
% filled orange saved-intervention markers above.
rq=u.Start.Value;
if isfinite(rq) && rq>=3 && rq<=t(end) && rq>=cut
    if isempty(b.Events) || ~any(abs([b.Events.Start]-rq)<1e-8)
        [~,j]=min(abs(t-rq));p=xyz(j,:);
        plot3(ax,p(1),p(2),p(3),'d','MarkerFaceColor','none','Color',[.55 .58 .63], ...
            'LineWidth',1.3,'HandleVisibility','off');
        xline(prof,t(j),':','Color',[.55 .58 .63]);
    end
end
prefix='';if relative,prefix='Δ ';end
xlabel(ax,[prefix 'East (m)']);ylabel(ax,[prefix 'North (m)']);zlabel(ax,[prefix 'Up (m)']);
xlabel(prof,'Time (s)');ylabel(prof,[prefix 'Up (m)']);xlim(prof,[cut t(end)]);
if showPlan
    xlabel(plan,[prefix 'East (m)']);ylabel(plan,[prefix 'North (m)']);
    if strcmp(u.PlanScale.Value,'Plan: independent (distorted)')
        set(plan,'DataAspectRatioMode','auto');title(plan,'Plan   /   INDEPENDENT scales — distorted aspect','Color',white,'FontSize',11);
    else
        set(plan,'DataAspectRatio',[1 1 1]);title(plan,'Plan   /   equal physical scale','Color',white,'FontSize',11);
    end
end
title(prof,'Height   /   relative to origin','Color',white,'FontSize',11);
if relative,title(prof,'Height   /   selected − reference','Color',white);end
v=[xyz(t>=cut,:);origin(t>=cut,:);lay];lo=min(v,[],1,'omitnan');hi=max(v,[],1,'omitnan');
center=(lo+hi)/2;width=max(hi-lo);radius=max(width*.61,.5);
angles=[64 25];side=strcmp(cam,'Side view');
switch cam
    case 'Top view',angles=[0 90];
    case 'Side view',angles=[90 0];
    case 'Follow aircraft',radius=10;center=[0 0 0];angles=[40 34];
end
if any(~isfinite(center)),center=[0 0 0];end
extent=radius*[1 1 1];
if follow,extent=[12 12 7];end % aircraft-centred with better viewport use
if ismember(cam,{'Full flight','Relative NED','Side view','Top view'})
    % Fit the enabled trajectories tightly (small margin only).
    extent=max(.52*(hi-lo),.35*[1 1 1]);
    if strcmp(cam,'Full flight')
        % Give nearly flat tracks readable cross-axis ticks without stretching data.
        extent=max(extent,.10*max(extent));
    end
end
if ~side,axis(ax,'equal');end
camproj(ax,'orthographic');
% A manual camera (set by wheel zoom / drag interaction) is honoured until
% Reset view; it survives playback, scrubbing and unrelated control changes.
lock=isstruct(ax.UserData) && isfield(ax.UserData,'CamLock') && ...
    isstruct(ax.UserData.CamLock) && strcmp(ax.UserData.CamLock.Mode,cam);
if lock
    L=ax.UserData.CamLock;extent=L.Extent;center=L.Target;view(ax,L.View); %#ok<NASGU>
end
limits(center);camtarget(ax,center);
if ~lock,view(ax,angles);end
camva(ax,'auto');xticks(ax,'auto');zticks(ax,'auto');
if side
    % Independent horizontal/vertical scaling fills the viewport; the actual
    % on-screen horizontal component is named in the title.
    set(ax,'DataAspectRatioMode','auto');
else
    axis(ax,'vis3d');
    if ~lock && strcmp(cam,'Full flight')
        % Fit the orthographic box to a wide viewport instead of a square.
        ray=camtarget(ax)-campos(ax);right=cross(ray,camup(ax));up=cross(right,ray);
        halfHeight=max(abs(up)*extent'/norm(up),abs(right)*extent'/(2.25*norm(right)));
        camva(ax,2*atand(1.04*halfHeight/norm(ray)));
        % Short projected axes otherwise stack tick labels at the near corner.
        if extent(1)<.16*max(extent),xticks(ax,round(center(1),2));end
        if extent(3)<.16*max(extent)
            z=zticks(ax);if numel(z)>2,zticks(ax,z([1 end]));end
        end
    end
end
yl=ylim(prof);if diff(yl)>0,ylim(prof,[yl(1) yl(2)+.08*diff(yl)]);end % keep lines clear of the Height title
ax.UserData=struct('CamCache',struct('Target',center,'Extent',extent,'Mode',cam), ...
    'CamLock',getLock());
tracks=flipud(findobj(ax,'Type','line','HandleVisibility','on'));
world=ax;
if follow
    % Rigid translation of the 3-D scene only. Leave plan and profile in
    % world coordinates and avoid changing axes/camera on each timer tick.
    world=hgtransform('Parent',ax);
    set(findall(ax,'Type','line'),'Parent',world);
end
% Fixed-height keyed rows stay together even as the scene resizes.
delete(allchild(u.LegendPanel));
if ~isempty(tracks)
    key=uigridlayout(u.LegendPanel,[numel(tracks)+1 2],'BackgroundColor',u.Ink, ...
        'RowHeight',[repmat({26},1,numel(tracks)) {'1x'}],'ColumnWidth',{36,'1x'}, ...
        'Padding',[0 0 0 14],'RowSpacing',2,'ColumnSpacing',5);
    for i=1:numel(tracks)
        h=tracks(i);swatch=uipanel(key,'BorderType','none','BackgroundColor',u.Ink);
        sample=uiaxes(swatch,'Visible','off','XLim',[0 1],'YLim',[0 1], ...
            'Units','normalized','Position',[0 0 1 1]);sample.Toolbar.Visible='off';
        line(sample,[0 1],[.5 .5],'Color',h.Color,'LineStyle',h.LineStyle,'LineWidth',h.LineWidth);
        name=strrep(h.DisplayName,'Forecast − realized truth','Forecast − truth');
        uilabel(key,'Text',name,'Tooltip',h.DisplayName,'Interpreter','none','FontColor',white,'FontSize',12);
    end
end
% Screen-adaptive display symbol: recognisable at any trajectory scale
% (metres to kilometres). A display symbol, never physical aircraft scale.
scale=.026*max(extent);
switch u.MarkerSize.Value
    case 'Aircraft: compact',scale=scale*.55;
    case 'Aircraft: large',scale=scale*1.6;
end
message=sprintf('Equal axes   /   display symbol (not physical scale, %.0f m span)   /   init 0–3 s',10.76*scale);
if follow,message='Follow   /   3D offsets from selected aircraft (m)   /   init 0–3 s';end
if relative,message='Relative NED   /   estimator layers: estimate − truth (retrospective)';end
if side
    upv=get(ax,'CameraUpVector');fpv=camtarget(ax)-campos(ax);
    rtv=cross(fpv,upv);[~,hi]=max(abs(rtv));comp={'East (m)','North (m)','Up (m)'};
    message=sprintf(['Side view   /   orthographic vertical profile   /   horizontal: %s   /   ' ...
        'non-equal display aspect (vertical scale differs from horizontal)'],comp{hi});
end
u.ViewTitle.Text=statusLine(at);
planes=gobjects(1,2);dots=gobjects(2,2);enabled=[show(1) alt && show(2)];
for i=find(enabled)
    planes(i)=simulation.FlightView(world,colors(i,:),u.Ink);
    if showPlan,dots(i,1)=plot(plan,nan,nan,'o','Color',colors(i,:),'MarkerSize',10-2*i,'LineWidth',1.7);end
    dots(i,2)=plot(prof,nan,nan,'o','Color',colors(i,:),'MarkerSize',10-2*i,'LineWidth',1.7);
end
scene=struct('Update',@update,'Planes',planes,'Scale',scale,'Map',map,'ReferenceRows',ia,'Comparison',d);
    function update(j)
        if ~isvalid(ax),return;end
        if show(3)||show(4),u.ViewTitle.Text=statusLine(t(j));end
        for m=find(enabled)
            if m==1
                row=ia(j);point=origin(j,:);track=a.Track;
            else
                row=j;point=xyz(j,:);track=T;
            end
            valid=row>0 && all(isfinite(point)) && t(j)>=cut;
            if ~valid
                planes(m).Visible='off';setDots(m,'off');continue
            elseif strcmp(planes(m).Visible,'off')
                planes(m).Visible='on';setDots(m,'on');
            end
            sc=scale;
            rot=coordinates.Quaternion2DCM(track.Q(row,:));
            planes(m).Matrix=[sc*map*rot point';0 0 0 1];
            if ishghandle(dots(m,1)),set(dots(m,1),'XData',point(1),'YData',point(2));end
            if ishghandle(dots(m,2)),set(dots(m,2),'XData',t(j),'YData',point(3));end
        end
        if follow,world.Matrix=[eye(3) -xyz(j,:)';0 0 0 1];end
    end
    function setDots(m,vis)
        for c=1:2
            if ishghandle(dots(m,c)),dots(m,c).Visible=vis;end
        end
    end
    function limits(p)
        set(ax,'XLim',p(1)+[-1 1]*extent(1),'YLim',p(2)+[-1 1]*extent(2),'ZLim',p(3)+[-1 1]*extent(3));
    end
    function layer(times,p,index,style,name,lw)
        mask=times>=cut & times<=t(end)+1e-8;times=times(mask);p=p(mask,:);
        if isempty(times),return;end
        lay=[lay;p(all(isfinite(p),2),:)]; %#ok<AGROW>
        % Break the line only across a VERIFIED reset discontinuity: the
        % initialization boundary when a real one-tick jump is present there.
        % Genuine motion is never suppressed by an unconditional displacement rule.
        split=[];
        if info.Verified && ~isempty(times)
            k=find(times>info.Time_s+1e-8,1);
            if ~isempty(k) && k>1 && norm(p(k,:)-p(k-1,:))>1,split=k;end
            if info.Time_s>=times(1) && info.Time_s<=times(end)
                xline(prof,info.Time_s,'-.','Color',[.62 .64 .68],'HandleVisibility','off');
            end
        end
        if ~isempty(split)
            first=true(numel(times),1);first(split)=false;
            ix=repelem((1:numel(times))',1+double(~first));
            times=times(ix);p=p(ix,:);p([diff(ix)==0;false],:)=nan;
        end
        plot3(ax,p(:,1),p(:,2),p(:,3),style,'Color',colors(index,:),'LineWidth',lw,'DisplayName',name);
        if showPlan,plot(plan,p(:,1),p(:,2),style,'Color',colors(index,:),'LineWidth',lw*.7);end
        plot(prof,times,p(:,3),style,'Color',colors(index,:),'LineWidth',lw*.7);
    end
    function msg=statusLine(tt)
        msg=message;
        parts={};
        if ~isempty(b.Navigation)
            if show(3) && isfield(b.Navigation,'EKF') && ~isempty(b.Navigation.EKF.Time_s)
                parts{end+1}=navStatus('EKF',true,tt); %#ok<AGROW>
            end
            if show(4) && isfield(b.Navigation,'UKF') && ~isempty(b.Navigation.UKF.Time_s)
                parts{end+1}=navStatus('UKF',true,tt); %#ok<AGROW>
            end
        end
        % No reconstruction present: no estimator status is shown at all.
        if ~isempty(parts),msg=[msg '   /   ' strjoin(parts,'   ')];end
    end
    function s=navStatus(name,enabled,tt)
        % Per-estimator status readout; unavailable status is reported as
        % unknown, never silently presented as healthy.
        s='';
        if ~enabled,return;end
        s=[name ': '];
        if isfield(b.Navigation,'Modes') && isfield(b.Navigation.Modes,name) && ~isempty(b.Navigation.Modes.(name))
            mo=b.Navigation.Modes.(name);[~,k]=min(abs(mo.Time_s-tt));
            s=[s char(string(mo.Mode(k)))];
        else
            s=[s 'status unknown'];
        end
    end
    function L=getLock()
        L=[];
        if isstruct(ax.UserData) && isfield(ax.UserData,'CamLock'),L=ax.UserData.CamLock;end
    end
end

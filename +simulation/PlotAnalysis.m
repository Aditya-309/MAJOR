function [note,onClock]=PlotAnalysis(ax,b,a,mode,trimOn,keep)
%PLOTANALYSIS Derived quantities on their actual common sample times.
% Comparison modes follow the same After-trim display policy as the Flight
% view (optional trimOn; default = verified initialization boundary only).
% Stored data are never modified; only the displayed time window changes.
if nargin<5,trimOn=[];end
if nargin<6,keep=[];end
legend(ax,'off');cla(ax,'reset');grid(ax,'on');hold(ax,'on');xlabel(ax,'Time (s)');
ink=[18 18 18]/255;orange=[249 115 22]/255;violet=[.77 .62 1];
set(ax,'Color',ink,'XColor',[.9 .9 .9],'YColor',[.9 .9 .9],'GridAlpha',.2, ...
    'ColorOrder',[orange;1 1 1;.3 .82 .99;violet;.3 .88 .6]);
note='Simulated data • values at common timestamps only. Navigation beyond the <10 m/s envelope is exploratory.';
onClock=true;labels={};
% Common display policy with the Flight view: hide the verified initialization
% portion by default via a per-track display mask (excluded samples never reach
% the axes, so they cannot influence automatic limits or draw crossing lines).
trim=simulation.TrimInfo(b.Track);
if isempty(trimOn),trimOn=trim.Verified;end
TA=simulation.TrimInfo(a.Track);
if trimOn && TA.Verified
    a.Track=maskTrack(a.Track,TA.Time_s); % per-track: the reference's own boundary
end
if trimOn && trim.Verified
    b.Track=maskTrack(b.Track,trim.Time_s);
end
t=b.Track.Time_s;d=simulation.CompareTrajectories(a.Track,b.Track);
same=strcmp(a.ID,b.ID);
compareModes={'Separation','3D separation','Horizontal separation','Signed altitude difference', ...
    'Along-track deviation','Cross-track deviation','Relative NED','Intervention magnification','Along and cross', ...
    'North component','East component','Down component','Speed comparison','Attitude comparison'};
if same && ismember(mode,compareModes)
    plot(ax,d.Time_s,zeros(size(d.Time_s)),'w','LineWidth',1.5);
    labels={'Zero — selected equals reference'};
    ylabel(ax,'Separation (m)');
    note=['No alternative is selected: this flight is compared with itself, so every separation is zero. ' ...
        'Compute an alternative flight to compare two different trajectories.'];
    title(ax,sprintf('%s   /   self-comparison %s',mode,b.ID(5:12)),'Color','w');
    [note,onClock]=finish(ax,ink,labels,note,onClock,trim,trimOn,b);
    return
end
switch mode
    case 'Separation'
        plot(ax,d.Time_s,[d.Separation,d.Horizontal,d.Vertical,d.Altitude],'LineWidth',1.5);labels={'3D','Horizontal','Vertical magnitude','Signed altitude'};ylabel(ax,'Separation (m)');
    case '3D separation'
        plot(ax,d.Time_s,d.Separation,'w','LineWidth',1.5);labels={'3D separation'};ylabel(ax,'Separation (m)');
    case 'Horizontal separation'
        plot(ax,d.Time_s,d.Horizontal,'w','LineWidth',1.5);labels={'Horizontal'};ylabel(ax,'Separation (m)');
    case 'Signed altitude difference'
        plot(ax,d.Time_s,d.Altitude,'w','LineWidth',1.5);labels={'Selected − reference'};ylabel(ax,'Altitude difference (m)');
    case 'Along-track deviation'
        plot(ax,d.Time_s,d.Along,'w','LineWidth',1.5);labels={'Along-track'};ylabel(ax,'Displacement (m)');
        note='Along the reference horizontal velocity; missing below 0.1 m/s.';
    case 'Cross-track deviation'
        plot(ax,d.Time_s,d.Cross,'w','LineWidth',1.5);labels={'Cross-track'};ylabel(ax,'Displacement (m)');
        note='Right positive from the reference velocity; missing below 0.1 m/s.';
    case 'Relative NED'
        plot(ax,d.Time_s,d.Delta,'LineWidth',1.5);labels={'North','East','Down'};ylabel(ax,'Selected − reference NED (m)');
    case {'North component','East component','Down component'}
        k=find(strcmp({'North component','East component','Down component'},mode));
        plot(ax,d.Time_s,d.Delta(:,k),'w','LineWidth',1.5);labels={mode};ylabel(ax,'Selected − reference (m)');
    case 'Intervention magnification'
        plot(ax,d.Time_s,d.Delta,'LineWidth',1.5);labels={'North','East','Down'};ylabel(ax,'Selected − reference NED (m)');
        span=[inf -inf];ev=b.Added;
        for i=1:numel(ev)
            e=ev(i);
            xline(ax,e.Start,':','Color',orange,'HandleVisibility','off');span=[min(span(1),e.Start-2.5) max(span(2),e.Start+2.5)];
        end
        if all(isfinite(span)) && span(2)>span(1),xlim(ax,span);end
        note='Magnified around added interventions; stored coordinates unchanged.';
    case 'Along and cross'
        plot(ax,d.Time_s,[d.Along,d.Cross]);labels={'Along','Cross'};ylabel(ax,'Displacement (m)');
        note='Horizontal reference velocity defines direction. Missing below 0.1 m/s.';
    case 'Altitude'
        plot(ax,a.Track.Time_s,a.Track.Anchor.Altitude_m-a.Track.P(:,3),'w','LineWidth',2);
        plot(ax,t,b.Track.Anchor.Altitude_m-b.Track.P(:,3),'--','Color',orange);labels={'Reference','Selected'};ylabel(ax,'MSL (m)');
        note='Includes the original initialization and trim reset, not continuous vertical motion.';
    case 'Speed'
        plot(ax,t,[b.Track.Airspeed hypot(b.Track.V(:,1),b.Track.V(:,2)) -b.Track.V(:,3)]);labels={'True airspeed','Horizontal groundspeed','Climb'};ylabel(ax,'Speed (m/s)');
    case 'Attitude'
        plot(ax,t,rad2deg(b.Track.Euler));labels={'Roll','Pitch','Yaw'};ylabel(ax,'Selected attitude (deg)');
    case 'Speed comparison'
        sA=interp1(a.Track.Time_s,a.Track.Airspeed,d.Time_s);
        sG=interp1(a.Track.Time_s,hypot(a.Track.V(:,1),a.Track.V(:,2)),d.Time_s);
        bA=interp1(t,b.Track.Airspeed,d.Time_s);bG=interp1(t,hypot(b.Track.V(:,1),b.Track.V(:,2)),d.Time_s);
        plot(ax,d.Time_s,[bA bG],'LineWidth',1.5);plot(ax,d.Time_s,[sA sG],'--','LineWidth',1.2);
        labels={'Selected airspeed','Selected groundspeed','Reference airspeed','Reference groundspeed'};
        ylabel(ax,'Speed (m/s)');note='Selected solid, reference dashed, on common timestamps only.';
    case 'Attitude comparison'
        plot(ax,d.Time_s,rad2deg(interp1(t,b.Track.Euler,d.Time_s)),'LineWidth',1.4);
        plot(ax,d.Time_s,rad2deg(interp1(a.Track.Time_s,a.Track.Euler,d.Time_s)),'--','LineWidth',1.1);
        labels={'Selected roll','Selected pitch','Selected yaw','Reference roll','Reference pitch','Reference yaw'};
        ylabel(ax,'Attitude (deg)');note='Selected solid, reference dashed, on common timestamps only.';
    case {'Roll comparison','Pitch comparison','Yaw comparison'}
        k=find(strcmp({'Roll comparison','Pitch comparison','Yaw comparison'},mode));
        sb=interp1(t,b.Track.Euler(:,k),d.Time_s);sa=interp1(a.Track.Time_s,a.Track.Euler(:,k),d.Time_s);
        if k==3
            % Circular heading: unwrap each series about its own start so the
            % 0/360 boundary never draws a false vertical jump. Display-only.
            sb=rad2deg(unwrap(deg2rad(sb)));sa=rad2deg(unwrap(deg2rad(sa)));
        else
            sb=rad2deg(sb);sa=rad2deg(sa);
        end
        plot(ax,d.Time_s,sb,'LineWidth',1.5);plot(ax,d.Time_s,sa,'--','LineWidth',1.2);
        labels={'Selected','Reference'};ylabel(ax,'Angle (deg)');
        note='Independent vertical scale per axis. Heading is unwrapped across 0/360 for display only; stored telemetry is unchanged.';
    case 'Estimation error'
        for k={'EKF','UKF'}
            if isempty(b.Navigation),break;end
            s=b.Navigation.(k{1});if isempty(s.Time_s),continue;end
            p=simulation.DisplayNavigation(s.State(:,1:3),b.Navigation.Anchor,b.Track.Anchor);
            plot(ax,s.Time_s,vecnorm(p-interp1(t,b.Track.P,s.Time_s),2,2),'DisplayName',k{1});
        end
        ylabel(ax,'Position error (m)');
    case 'Navigation modes'
        modes=["NORMAL","DEGRADED","DENIED","RECOVERING"];
        for k={'EKF','UKF'}
            if isempty(b.Navigation),break;end
            s=b.Navigation.Modes.(k{1});if isempty(s),continue;end
            [ok,y]=ismember(string(s.Mode),modes);y(~ok)=nan;
            stairs(ax,s.Time_s,y,'DisplayName',k{1});
        end
        yticks(ax,1:4);yticklabels(ax,modes);ylim(ax,[.5 4.5]);
        ylabel(ax,'Navigation mode');
    case 'Recovery'
        if ~isempty(b.Navigation)
            for k={'EKF','UKF'}
                r=b.Navigation.Recovery.(k{1});if isempty(r),continue;end
                p=[r.OperationalRecoveryConfirmed_s];q=[r.ScheduledEnd_s];
                if numel(p)==numel(q) && any(isfinite(p)),scatter(ax,q,p-q,50,'DisplayName',k{1});end
            end
        end
        xlabel(ax,'Scheduled event end (s)');ylabel(ax,'Delay to operational confirmation (s)');
        note='Only confirmed recoveries have a plotted delay. Absence of a point does not imply zero recovery time.';
    case {'Forecast versus flight','Forecast versus flight (North)','Forecast versus flight (East)','Forecast versus flight (Down)'}
        if ~isempty(b.Forecast)
            f=b.Forecast;z=simulation.DisplayNavigation(f.P,b.Navigation.Anchor,b.Track.Anchor);
            mask=t>=f.Time_s(1)-1e-8 & t<=f.Time_s(end)+1e-8;
            ci=find(strcmp(mode,{'Forecast versus flight (North)','Forecast versus flight (East)','Forecast versus flight (Down)'}));
            if isempty(ci),cols=1:3;else,cols=ci;end
            plot(ax,t(mask),b.Track.P(mask,cols),'LineWidth',2);
            plot(ax,f.Time_s,z(:,cols),'-.','Color',violet,'LineWidth',2);
            comp={'North','East','Down'};
            if isempty(ci)
                labels={'Realized N','Realized E','Realized D','Causal N','Causal E','Causal D'};
            else
                labels={['Realized ' comp{ci}],['Causal ' comp{ci}]};
                note=[comp{ci} ' component only • independent vertical scale. '];
            end
            ylabel(ax,'Local NED (m)');
            note=[note sprintf('%s • origin %.3f s • horizon %.3f s • endpoint error %.5g m • degradation status: %s.', ...
                f.Model,f.Origin_s,f.Horizon_s,f.EndpointError_m,degradationText(b))];
            xlim(ax,[f.Time_s(1) f.Time_s(end)]);
        end
    case 'Forecast error'
        if ~isempty(b.Forecast)
            f=b.Forecast;plot(ax,f.Time_s,f.Error_m,'Color',violet);labels={'Position norm'};ylabel(ax,'Error (m)');
            note=sprintf('Origin %.3f s • horizon %.3f s • retrospective endpoint error %.5g m • degradation status: %s. Truth used for scoring only.', ...
                f.Origin_s,f.Horizon_s,f.EndpointError_m,degradationText(b));
            xlim(ax,[f.Time_s(1) f.Time_s(end)]);
        end
    case 'Covariance'
        if ~isempty(b.Forecast)
            f=b.Forecast;spread=@(c)sqrt(reshape(c(1,1,:)+c(2,2,:)+c(3,3,:),[],1));
            plot(ax,f.Time_s,spread(f.Cov),'-','LineWidth',2);plot(ax,f.Time_s,spread(f.UT.Cov),'--','LineWidth',1.6);
            labels={'Jacobian','Unscented'};ylabel(ax,'Position RMS spread (m)');note=f.CovarianceSource;
            if ~isempty(b.MC),plot(ax,f.Time_s,spread(b.MC.Cov),':','LineWidth',2);labels{end+1}='Empirical';end
            xlim(ax,[f.Time_s(1) f.Time_s(end)]);
        end
    case {'Monte Carlo','Monte Carlo (North)','Monte Carlo (East)','Monte Carlo (Down)'}
        if ~isempty(b.MC)
            m=b.MC;
            if isempty(b.Forecast),tx=m.Time_s;else,tx=b.Forecast.Time_s;end
            ci=find(strcmp(mode,{'Monte Carlo (North)','Monte Carlo (East)','Monte Carlo (Down)'}));
            comp={'North','East','Down'};
            if isempty(ci),sel=1:3;else,sel=ci;end
            for c=sel
                y=reshape(m.Paths(:,c,:),numel(tx),[]);
                plot(ax,tx,y(:,1:min(end,50)),'Color',[.36 .34 .49],'HandleVisibility','off');
                fill(ax,[tx(:);flipud(tx(:))],[m.Lower(:,c);flipud(m.Upper(:,c))],violet, ...
                    'FaceAlpha',.22,'EdgeColor','none','DisplayName',['95% ' comp{c}]);
                plot(ax,tx,m.Mean(:,c),'w','LineWidth',2,'DisplayName',['Mean ' comp{c}]);
            end
            labels={};
            for c=sel,labels(end+1:end+2)={['95% ' comp{c}],['Mean ' comp{c}]};end
            ylabel(ax,'Local NED (m)');
            note=sprintf('Up to 50 sampled paths per component • mean • pointwise 95%% empirical bounds%s (%d valid / %d requested) • not simultaneous bands or confidence intervals.', ...
                suffix(ci),m.ValidCount,m.Count);
            xlim(ax,[tx(1) tx(end)]);
        end
    case 'Sensitivity'
        if ~isempty(b.MC)
            bar(ax,b.MC.Sensitivity);xlabel(ax,'Input');ylabel(ax,'Endpoint correlation');
            if isfield(b.MC,'SensitivityInputs'),names=b.MC.SensitivityInputs;else,names={'East wind','Control gain'};end
            xticks(ax,1:numel(names));xticklabels(ax,names);labels={'N','E','D'};onClock=false;
            note='Marginal correlations, not causal. Constant inputs are undefined. Forecast: endpoint position. Physical: endpoint effect.';
        end
    case {'Matched effects','Convergence'}
        if ~isempty(b.MC)
            m=b.MC;onClock=false;
            if isempty(b.Forecast)
                draws=m.Effects;bounds=m.MeanCI;count=(1:m.Valid)';avg=m.RunningMean;role='JSBSim command versus wind-matched baseline';
            else
                draws=m.Effect.Endpoint;bounds=[m.Effect.MeanCILower(end,:);m.Effect.MeanCIUpper(end,:)];
                count=m.Convergence.ValidPairs;avg=m.Convergence.MeanEffect;role='Hypothetical turn-rate increment, not a control input';
            end
            comp={'North effect','East effect','Down effect'};nc=min([3 size(draws,2) size(avg,2)]);
            if strcmp(mode,'Matched effects')
                for c=1:nc,plot(ax,1:size(draws,1),draws(:,c),'o','DisplayName',comp{c});end
                xlabel(ax,'Valid pair');
            else
                for c=1:nc,plot(ax,count,avg(:,c),'-o','DisplayName',[comp{c} ' mean']);end
                xlabel(ax,'Valid pairs');
            end
            labels=comp(1:nc);ylabel(ax,'Endpoint effect (m)');
            if size(bounds,2)>=nc
                note=sprintf(['%s • %d pairs • per-component approximate 95%% t CI for the mean ' ...
                    'N [%.6g, %.6g] E [%.6g, %.6g] D [%.6g, %.6g] m — not prediction intervals.'], ...
                    role,size(draws,1),bounds(1,1),bounds(2,1),bounds(1,2),bounds(2,2),bounds(1,3),bounds(2,3));
            else
                note=sprintf('%s • %d pairs • approximate 95%% t CI for the mean — not a prediction interval.',role,size(draws,1));
            end
        end
end
title(ax,sprintf('%s   /   %s  vs  %s',mode,b.ID(5:12),a.ID(5:12)),'Color','w');
[note,onClock]=finish(ax,ink,labels,note,onClock,trim,trimOn,b);
if ~isempty(keep) && isstruct(keep) && strcmp(keep.Metric,mode) && isfield(keep,'XLim')
    if ~isempty(keep.XLim),xlim(ax,keep.XLim);end
    if ~isempty(keep.YLim),ylim(ax,keep.YLim);end
    note=[note ' Manual analysis limits preserved across timeline movement.'];
end
end
function [note,onClock]=finish(ax,ink,labels,note,onClock,trim,trimOn,b)
% Shared ending: empty-data honesty, event markers, trim cut and legend.
if isempty(ax.Children)
    onClock=false;note='No applicable data. Select a saved branch with the required reconstruction, recovery or forecast.';
    text(ax,.5,.5,'Not available for this branch','Units','normalized','HorizontalAlignment','center','Color','w');return
end
orange=[249 115 22]/255;grey=[.62 .64 .68];
% Event-time markers belong to time-based views only; they never enter the
% legend (HandleVisibility off), so series labels map to series objects only.
if onClock
    for i=1:numel(b.Events)
        e=b.Events(i);
        xline(ax,e.Start,':','Color',orange,'HandleVisibility','off');
        if numel(b.Realized)>=i && isfinite(b.Realized(i))
            xline(ax,b.Realized(i),'-','Color',[1 .8 .4],'HandleVisibility','off');
        end
    end
    if any(~cellfun(@isempty,{b.Events.Kind}))
        note=[note ' Markers: dotted orange = requested intervention, solid amber = realized time.'];
    end
    if trim.Verified && trimOn
        xline(ax,trim.Time_s,'-.','Color',grey,'HandleVisibility','off');
        note=[note ' After-trim display: the verified initialization reset at ' sprintf('%.4g',trim.Time_s) ...
            ' s and everything before it is excluded; stored data are unchanged.'];
        % Belt and braces with the data mask: never show a window before the
        % verified boundary, whatever the axes autoscale state.
        ax.XLim=[max(ax.XLim(1),trim.Time_s) ax.XLim(2)];
    end
    try, ax.XAxis.TickLabelFormat='%.6g'; catch, end
end
% Explicit legend-handle verification: series objects in creation order are
% paired with their labels and named via DisplayName; the legend is built from
% those exact handles. Any count mismatch is flagged in the caption instead of
% silently mislabelling curves.
kids=flipud(allchild(ax));hh=gobjects(0,1);
for i=1:numel(kids)
    if isgraphics(kids(i)) && strcmp(get(kids(i),'HandleVisibility'),'on') && ...
            ismember(get(kids(i),'Type'),{'line','bar','scatter','patch','surface','histogram'})
        hh(end+1,1)=kids(i); %#ok<AGROW>
    end
end
if isempty(labels)
    lg=legend(ax,'show');
else
    n=min(numel(hh),numel(labels));
    for i=1:n,set(hh(i),'DisplayName',labels{i});end
    lg=legend(ax,hh(1:n),labels(1:n));
    if numel(hh)~=numel(labels)
        note=[note sprintf(' Legend verification: %d labels for %d plotted series — mismatch flagged, %d paired explicitly.', ...
            numel(labels),numel(hh),n)];
    end
end
set(lg,'Color',ink,'TextColor','w','Box','off','Location','northeastoutside','AutoUpdate','off','FontSize',9);
end
function tr=maskTrack(tr,cut)
% Per-track display mask: drop samples before a verified reset so no line
% segment crosses the discontinuity and excluded samples cannot affect limits.
t=tr.Time_s;keep=t>=cut-1e-9;
fns=fieldnames(tr);
for i=1:numel(fns)
    v=tr.(fns{i});
    if isnumeric(v) && ~isscalar(v) && size(v,1)==numel(t),tr.(fns{i})=v(keep,:);end
end
end
function s=degradationText(b)
s='unknown (no authoritative upstream flag)';
if isfield(b.Forecast,'DegradationStatus')
    switch b.Forecast.DegradationStatus
        case 'recorded', s='assessed (recorded per-sample flags)';
        case 'derived-from-recorded-modes', s='assessed (derived from recorded navigation modes)';
    end
end
end
function s=suffix(ci)
s='';
if ~isempty(ci)
    comp={'North','East','Down'};
    s=sprintf(' (%s component only)',comp{ci});
end
end

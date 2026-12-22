function update=chart(parent,D,api)
update=[];
% Draw the supplied sample coordinates verbatim. Never join different clocks.
g=uigridlayout(parent,[3 1],'RowHeight',{'1x',33,72},'BackgroundColor',[.075 .083 .102],'Padding',[4 2 4 2]);
ax=uiaxes(g);hold(ax,'on');grid(ax,'on');ax.Color=[.05 .06 .075];ax.XColor='w';ax.YColor='w';ax.ZColor='w';ax.GridColor=[.62 .69 .78];
original=[];
title(ax,D.Title,'Color','w','Interpreter','none');xlabel(ax,'Time (s)');ylabel(ax,D.Unit,'Interpreter','none');
colors=[1 .49 .14;.27 .82 1;.42 .96 .68;.82 .65 1;1 .79 .29;.94 .41 .66;.85 .93 1];styles={'-','--','-.',':'};
h=gobjects(0);three=false;names={};
for k=1:numel(D.Series)
    r=D.Series(k);if isempty(r.X)||isempty(r.Y)||~any(isfinite(r.Y)),continue;end
    props={'DisplayName',char(r.Name),'Color',colors(1+mod(k-1,7),:),'LineStyle',styles{1+mod(k-1,4)},'LineWidth',1.45};
    if isfield(r,'Z')&&~isempty(r.Z)
        three=true;obj=plot3(ax,r.X,r.Y,r.Z,props{:});
    else
        n=0;
        if numel(r.X)>1 && (contains(D.Unit,'0/1')||contains(D.Unit,'0 / 1')||strcmp(D.Unit,'code'))
            obj=stairs(ax,r.X,r.Y,props{:});
        else
            xValues=r.X(:);yValues=r.Y(:);
            if isfield(D,'BreakTime')
                cut=find(xValues>=D.BreakTime,1);
                if ~isempty(cut)&&cut>1
                    xValues=[xValues(1:cut-1);NaN;xValues(cut:end)];
                    yValues=[yValues(1:cut-1);NaN;yValues(cut:end)];
                end
            end
            obj=plot(ax,xValues,yValues,props{:});n=nnz(isfinite(r.Y));
        end
        if n>0 && n<3,obj.Marker='o';end
    end
    h(end+1)=obj;names{end+1}=char(r.Name); %#ok<AGROW>
end
eventNotes={};
if three
    xlabel(ax,'East (m)');ylabel(ax,'North (m)');zlabel(ax,'Up (m)');view(ax,39,24);axis(ax,'equal');
    pad3D();
elseif isfield(D,'Events')
    for eventIndex=1:numel(D.Events)
        if ~isfinite(D.Events(eventIndex)),continue;end
        xline(ax,D.Events(eventIndex),':','Color',[1 .75 .4],'HandleVisibility','off');
        eventNotes{end+1}=sprintf('%s: %.8g s',D.Labels{eventIndex},D.Events(eventIndex)); %#ok<AGROW>
    end
end
if strcmp(D.Unit,'code')
    ylabel(ax,'Navigation mode');yticks(ax,0:3);yticklabels(ax,{'Normal','Degraded','Denied','Recovering'});ylim(ax,[-.3 3.3]);
elseif strcmp(D.Unit,'0 / 1')||strcmp(D.Unit,'available (0/1)')
    ylabel(ax,'Availability');yticks(ax,[0 1]);yticklabels(ax,{'Unavailable','Available'});ylim(ax,[-.1 1.1]);
end
if isfield(D,'ExpectedMean')&&~isempty(h),yline(ax,D.ExpectedMean,':',sprintf('Expected mean %g',D.ExpectedMean),'Color','w','HandleVisibility','off');end
if ~isempty(h)
    lg=legend(ax,h,'Location','southoutside','Interpreter','none','Color',g.BackgroundColor,'TextColor','w','NumColumns',min(4,numel(h)),'AutoUpdate','off');lg.ItemHitFcn=@(~,e)toggle(e.Peer);
else
    text(ax,.5,.5,'No applicable samples','Units','normalized','HorizontalAlignment','center','Color','w');
end
notes=char(join(reshape(string(D.Note),[],1),newline));
if ~isempty(eventNotes),notes=[notes newline 'Dotted markers   /   ' strjoin(eventNotes,'  •  ')];end
if three,how='Compare east, north and relative height in metres at equal scale. A break can mark a trim reset; do not infer absolute altitude.';
else,how=['Read left to right at the recorded times. Vertical scale: ' char(D.Unit) '. Compare only overlapping valid samples.'];end
explanation=describe(D.Title,how,notes);
if three && isfield(D,'Flight')
    explanation=[explanation newline 'Blue marker: the truth sample nearest the flight clock. Flags are last observed, not interpolated.'];
    data=D.Flight;g.ColumnWidth={'1x',228};ax.Layout.Column=1;ax.Layout.Row=1;
    panel=uigridlayout(g,[4 1],'RowHeight',{24,35,26,'1x'},'BackgroundColor',g.BackgroundColor,'Padding',[6 4 6 4]);
    panel.Layout.Row=1;panel.Layout.Column=2;
    uilabel(panel,'Text','FLIGHT CLOCK   /   s','FontColor',[1 .53 .18],'FontWeight','bold');
    clock=uislider(panel,'Limits',[data.Time(1) data.Time(end)],'Value',data.Time(end),'MajorTicks',[],'MinorTicks',[]);
    api.help(clock,'Inspect a recorded truth sample. Sensor readings show their own latest timestamp at or before this instant.',{});
    instant=uilabel(panel,'Text','','FontColor','w','FontSize',16);
    readings=uitextarea(panel,'Editable','off');api.help(readings,'Saved simulator state and latest sensor flags. Available does not mean accepted. TAS is ideal airspeed; MSL is height above sea level.',{});
    dot=plot3(ax,NaN,NaN,NaN,'o','MarkerSize',8,'MarkerFaceColor',[.28 .82 1],'MarkerEdgeColor','w','HandleVisibility','off');
    clock.ValueChangingFcn=@(~,e)readAt(e.Value);clock.ValueChangedFcn=@(~,e)readAt(e.Value);readAt(clock.Value);
end
if ~three&&isfield(D,'Summary')
    % Keep the full recorded lines. Avoid scanning all samples on every
    % zoom reset. Keep native picking and data tips available.
    original=[ax.XLim ax.YLim];
end
if three,tools=vyom.ui.graphTools(g,ax,api,@current,@reset);
else,tools=vyom.ui.graphTools(g,ax,api,@current,@reset,@scale);end
if ~three&&~isempty(h)
    tools.ColumnWidth=[tools.ColumnWidth {86}];fit=uibutton(tools,'Text','Fit visible','ButtonPushedFcn',@(~,~)fitVisible());
    api.help(fit,'Fit both axes to the finite samples of visible traces. Click legend keys to hide or restore lines.',{});
    if all(arrayfun(@(q)isa(q,'matlab.graphics.chart.primitive.Line'),h))&&numel(h)==numel(D.Series),update=@replace;end
end
if three && isfield(D,'Flight'),tools.Layout.Row=2;tools.Layout.Column=[1 2];end
info=uitextarea(g,'Editable','off','Value',splitlines(string(notes)));api.help(info,'Result summary. Click a legend key to show or hide its series.',{});
if three && isfield(D,'Flight'),info.Layout.Row=3;info.Layout.Column=[1 2];end
    function value=current(),value=explanation;end
    function s=describe(name,reading,summary)
        s=sprintf('1  Shows   %s\n2  Read   %s • %s\n3  Recorded result   %s\n4  Limits   Missing values are not zeros. Overlap is not proof of accuracy. Use legend keys to isolate traces.',name,strjoin(names,' / '),reading,summary);
    end
    function changed=replace(next)
        changed=false;
        if numel(next.Series)~=numel(h)||isempty(h)||~isequal({next.Series.Name},names)||~strcmp(next.Unit,D.Unit)||~isequal(fieldnames(next),fieldnames(D)),return;end
        for field={'BreakTime','Events','Labels'}
            if isfield(next,field{1})&&~isequaln(next.(field{1}),D.(field{1})),return;end
        end
        for j=1:numel(h)
            x=next.Series(j).X(:);y=next.Series(j).Y(:);
            if nnz(isfinite(y))<3,return;end
            if isfield(next,'BreakTime')
                q=find(x>=next.BreakTime,1);
                if ~isempty(q)&&q>1,x=[x(1:q-1);NaN;x(q:end)];y=[y(1:q-1);NaN;y(q:end)];end
            end
            set(h(j),'XData',x,'YData',y,'Visible','on','Marker','none');
        end
        title(ax,next.Title,'Color','w','Interpreter','none');notes=char(join(reshape(string(next.Note),[],1),newline));
        if ~isempty(eventNotes),notes=[notes newline 'Dotted markers   /   ' strjoin(eventNotes,'  •  ')];end
        info.Value=splitlines(string(notes));explanation=describe(next.Title,how,notes);
        axis(ax,'auto');original=[ax.XLim ax.YLim];changed=true;
    end
    function fitVisible()
        lo=[Inf Inf];hi=-lo;
        for trace=reshape(h,1,[])
            if strcmp(trace.Visible,'off'),continue;end
            xy=[trace.XData(:) trace.YData(:)];xy=xy(all(isfinite(xy),2),:);if isempty(xy),continue;end
            lo=min(lo,min(xy,[],1));hi=max(hi,max(xy,[],1));
        end
        if any(~isfinite(lo)),return;end
        pad=max(.04*(hi-lo),max(1,abs(lo))*1e-9);ax.XLim=[lo(1)-pad(1) hi(1)+pad(1)];ax.YLim=[lo(2)-pad(2) hi(2)+pad(2)];
    end
    function scale(factor)
        xx=ax.XLim;yy=ax.YLim;
        set(ax,'XLim',mean(xx)+(xx-mean(xx))/factor,'YLim',mean(yy)+(yy-mean(yy))/factor);
    end
    function readAt(x)
        [~,idx]=min(abs(data.Time-x));t=data.Time(idx);pos=data.Position(idx,:);vel=data.Velocity(idx,:);
        set(dot,'XData',pos(2),'YData',pos(1),'ZData',-pos(3));instant.Text=sprintf('%.3f / %.3f s',t,data.Time(end));
        values={sprintf('MSL   %.2f m',data.Altitude(idx)),sprintf('Ground   %.2f m/s',hypot(vel(1),vel(2))),sprintf('Climb   %+.2f m/s',-vel(3)), ...
            sprintf('Roll / pitch / yaw (°)\n%.1f   %.1f   %.1f',data.Euler(idx,:)),'TAS   unavailable'};
        if isfield(data,'TAS')
            v=data.TAS;j=find(v.Time<=t,1,'last');
            if ~isempty(j)&&v.OK(j)==1&&isfinite(v.Value(j)),values{5}=sprintf('TAS %.2f m/s @ %.3f s',v.Value(j),v.Time(j));end
        end
        for s={'GNSS','IMU','Magnetometer','AirData'}
            key=s{1};msg='not recorded';
            if isfield(data,key)
                v=data.(key);j=find(v.Time<=t,1,'last');
                if ~isempty(j),tags={'off','available'};msg=sprintf('%s @ %.3f s',tags{1+(v.OK(j)==1)},v.Time(j));end
            end
            values{end+1}=[key '   ' msg]; %#ok<AGROW>
        end
        readings.Value=values;
    end
    function reset()
        if ~isempty(original),set(ax,'XLim',original(1:2),'YLim',original(3:4));return;end
        axis(ax,'auto');if three,axis(ax,'equal');view(ax,39,24);pad3D();end
    end
    function pad3D()
        box=[ax.XLim;ax.YLim;ax.ZLim];width=diff(box,1,2);half=max(width,.24*max(width))/2;
        centre=mean(box,2);box=[centre-half centre+half];
        set(ax,'XLim',box(1,:),'YLim',box(2,:),'ZLim',box(3,:));
    end
    function toggle(q),q.Visible=~strcmp(q.Visible,'on');end
end

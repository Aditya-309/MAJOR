function u=LabLayout()
%LABLAYOUT Local R2024b styling. No root defaults, no startup simulation.
ink=[18 18 18]/255;card=[28 31 36]/255;control=[48 51 59]/255;accent=[249 115 22]/255;white=[245 245 245]/255;mute=[201 208 218]/255;
u.Orange=accent;u.Ink=ink;u.Card=card;u.White=white;
name='MAJOR — Interactive Flight Simulation Laboratory';
s=get(groot,'ScreenSize');wh=min([1480 820],s(3:4)-[48 94]);
u.Figure=uifigure('Visible','off','Name',name,'Color',ink,'Position',[24 48 wh]);
f=u.Figure;
outer=grid(f,{'1x'},{'1x'},ink);outer.Scrollable='on';outer.Padding=0;
u.Body=grid(outer,{40,72,'1x',40,42,20},{'1x',366},ink);g=u.Body;g.Padding=[10 5 10 5];g.RowSpacing=4;
u.Viewport=outer;
head=grid(g,{40},{'1x',95,96,100,94,100,146},ink);put(head,1,[1 2]);
titleBox=grid(head,{21,15},{'1x'},ink);titleBox.RowSpacing=1;
label(titleBox,name,white,17,'bold');label(titleBox,'Block 12 | What-If Simulation and Trajectory Prediction',mute,12);
u.Flight=button(head,'Flight',true);u.Analysis=button(head,'Analysis');u.Help=button(head,'Quick start');u.Demo=button(head,'Use demo');u.Library=button(head,'Library');
u.State=label(head,'No flight loaded',accent,13,'bold');u.State.HorizontalAlignment='right';
h=grid(g,{30,0,38},{58,'1x',92,128,108,210},ink);put(h,2,[1 2]);h.RowSpacing=2;u.SourceGrid=h;
label(h,'Source',mute);u.Source=drop(h,{'Run_001_20261213_205518'});u.Source.Editable='on';
u.LoadButton=button(h,'Load',true);u.SpanBox=grid(h,{30},{52,'1x'},ink);u.Configure=button(h,'Settings');
u.Pending=label(h,'',accent,12,'bold');
q=grid(h,{30},{66,100,66,130,54,48,44,48,40,48,46,48,'1x'},ink);put(q,2,[1 6]);
q.ColumnSpacing=5;u.Settings=q;
label(u.SpanBox,'Span (s)',mute,12);u.Span=number(u.SpanBox,30);u.Span.Limits=[5 300];
label(q,'Noise seed',mute,12);u.Seed=number(q,22);u.Seed.Limits=[1 2^32-1];u.Seed.FontSize=12;
u.Seed.Tooltip='Synthetic sensor-noise seed for regenerated measurements.';
label(q,'Corruption',mute,12);u.Corrupt=drop(q,{'No extra (0%)','Custom severity'});u.Corrupt.FontSize=12;
u.Corrupt.ItemsData={'Clean (0 %)','Custom severity'};
u.Corrupt.Tooltip='0% adds no Block 8 corruption. Measurements may still contain noise.';
label(q,'GNSS %',mute);u.CGNSS=number(q,0);u.CGNSS.Limits=[0 100];u.CGNSS.FontSize=12;
label(q,'IMU %',mute);u.CIMU=number(q,0);u.CIMU.Limits=[0 100];u.CIMU.FontSize=12;
label(q,'Air %',mute);u.CAIR=number(q,0);u.CAIR.Limits=[0 100];u.CAIR.FontSize=12;
label(q,'Mag %',mute);u.CMAG=number(q,0);u.CMAG.Limits=[0 100];u.CMAG.FontSize=12;
u.ZeroNote=label(q,'0% adds no Block 8 corruption. Measurements may still contain noise.',mute,11);u.ZeroNote.WordWrap='on';
u.SourceInfo=label(h,'  No flight loaded. Choose a source and press Load.',white,13);put(u.SourceInfo,3,[1 6]);
u.SourceInfo.WordWrap='on';u.SourceInfo.BackgroundColor=card;
u.Scene=grid(g,{30,'1x',150,38},{'1x',152},ink);put(u.Scene,3,1);v=u.Scene;v.RowSpacing=4;
bar=grid(v,{30},{'1.3x','0.8x','0.55x','1.12x','1.08x',82,74,48,48,71,81,54},ink);put(bar,1,[1 2]);bar.ColumnSpacing=3;
u.Camera=drop(bar,{'Full flight','Follow aircraft','Top view','Side view','Relative NED'});
u.Reset=button(bar,'Reset view');u.Reset.Tooltip='Reset view: restore the default camera and zoom for the selected mode.';
u.FitAll=button(bar,'Fit all');u.FitAll.Tooltip='Fit all: frame the complete displayed geometry.';

u.Camera.Value='Follow aircraft';u.Camera.Tooltip='Camera mode. Follow keeps the selected aircraft visible; full flight shows complete geometry.';
u.PlanScale=drop(bar,{'Plan: equal','Plan: distorted'});u.PlanScale.ItemsData={'Plan: equal scale','Plan: independent (distorted)'};
u.MarkerSize=drop(bar,{'Size: auto','Size: small','Size: large'});u.MarkerSize.ItemsData={'Aircraft: adaptive','Aircraft: compact','Aircraft: large'};
items={'Reference','Selected','EKF','UKF','Forecast','After trim'};
u.Layers=gobjects(1,6);
for k=1:6
    u.Layers(k)=uicheckbox(bar,'Text',items{k},'Value',k<6,'FontSize',12,'FontColor',white);
end
u.Layers(2).FontColor=accent;u.Layers(3).FontColor=[.36 .94 .69];u.Layers(4).FontColor=[.34 .84 1];u.Layers(5).FontColor=[.82 .68 1];
u.PlanToggle=uicheckbox(bar,'Text','Plan','Value',false,'FontSize',12,'FontColor',white);
u.PlanToggle.Tooltip='Show the optional top-view plan graph beside the height comparison.';
viewBox=grid(v,{18,'1x'},{'1x'},ink);put(viewBox,2,1);viewBox.RowSpacing=0;
u.ViewTitle=label(viewBox,'',mute,12);u.ViewTitle.HorizontalAlignment='center';
plotBox=uipanel(viewBox,'BackgroundColor',ink,'BorderType','none','AutoResizeChildren','off');
u.Axes=uiaxes(plotBox,'Units','normalized','Position',[.075 .11 .89 .87]);
u.Axes.PositionConstraint='innerposition';
u.Profiles=grid(v,{'1x'},{0,'1x'},ink);put(u.Profiles,3,[1 2]);u.Profiles.ColumnSpacing=0;
u.Plan=uiaxes(u.Profiles);u.Profile=uiaxes(u.Profiles);
u.LegendPanel=uipanel(v,'BackgroundColor',ink,'BorderType','none');put(u.LegendPanel,2,2);
u.Plan.Visible='off'; % optional and hidden by default; profile is full width
u.Live=label(v,'  No flight loaded',white,13);put(u.Live,4,[1 2]);u.Live.BackgroundColor=card;
u.Stats=grid(g,{32,'1x',60},{'1x','1x',132,112},ink);put(u.Stats,3,1);u.Stats.Visible='off';
u.Group=drop(u.Stats,{'Flight comparison','Detailed comparison','Navigation performance','Forecast and uncertainty','Sensitivity and statistics'});put(u.Group,1,1);
u.Metric=drop(u.Stats,{'Separation'});put(u.Metric,1,2);
u.Zoom=drop(u.Stats,{'Zoom: combined','Zoom: horizontal','Zoom: vertical'});put(u.Zoom,1,3);
u.Zoom.Tooltip='Scroll zoom on this chart: combined, horizontal-only or vertical-only. Manual limits are kept while scrubbing.';
u.ChartReset=button(u.Stats,'Reset chart');put(u.ChartReset,1,4);
u.ChartReset.Tooltip='Reset chart: restore automatic analysis limits and clear manual chart zoom.';
u.Chart=uiaxes(u.Stats);put(u.Chart,2,[1 4]);
u.Caption=label(u.Stats,'',mute);u.Caption.WordWrap='on';put(u.Caption,3,[1 4]);
u.Guide=grid(g,{'1x'},{'1x'},card);put(u.Guide,3,1);u.Guide.Visible='off';
uitextarea(u.Guide,'Editable','off','FontSize',15,'BackgroundColor',card,'FontColor',white,'Value',{
    'FIRST FLIGHT    /    Cessna 172P';'';
    '1    Use demo sets the source and a 30 s span. Click Load. Play, then Pause. Drag or enter an exact start time. All times use recorded samples.';'';
    '2    Initialization can include a simulator trim reset (demo: at 2 s, position 117 m and altitude 13 m in one sample). After trim (default) hides only that display portion; turn it off for the complete raw history. Timeline keeps absolute simulation time; stored data are never smoothed or edited.';'';
    '3    At 20 s choose Physical What-If → Aileron → window. Use +0.005 for 2 s. A normalized command is a fraction of control range, not degrees. Step holds; ramp rises then holds; window returns.';'';
    '4    Compute Alternative Flight. White is the reference; orange is the alternative. A white outline and orange aircraft can coincide. Resume. Follow zooms in. Relative NED and Analysis show small differences directly.';'';
    '5    Select a flight in the tree to branch again. Compare to Parent or Root. Each success saves automatically with a readable name (SIMnnn_...). Library searches all saved experiments and can load any of them; Catalog writes ExperimentIndex files. Details shows IDs, timing and history.';'';
    '6    Navigation changes measurements only. Combined adds a physical change and a sensor window. Dashed EKF / dotted UKF reconstruct the flight. Imports are overlays; new branches regenerate sensors.';'';
    '7    Future Prediction uses a forward filter, not future truth. Purple shows a constant-turn hypothesis, not control response. Shading is ±1 analytical vertical standard deviation. Empirical intervals are pointwise, not simultaneous.';'';
    'The local step approximation is API only. The navigation model retains its <10 m/s restriction. Results outside it are exploratory. No real-world probability or safety claims.'});
side=grid(g,{'1x'},{'1x'},card);put(side,3,2);side.Padding=[10 8 10 8];side.Scrollable='on';u.Side=side;
u.Form=grid(side,{30,36,27,27,27,27,27,27,27,27,27,27,36,64,34,30,96,36},{154,'1x'},card);a=u.Form;a.RowSpacing=3;
u.Mode=drop(a,{'Physical What-If','Navigation What-If','Future Prediction','Combined Experiment'});put(u.Mode,1,[1 2]);
u.Explain=label(a,'',mute,12);put(u.Explain,2,[1 2]);u.Explain.WordWrap='on';
row(3,'Parameter','Kind',drop(a,simulation.Channels()));
u.Kind.Items={'Aileron','Elevator','Rudder','Throttle','North wind','East wind','Down wind'};u.Kind.ItemsData=simulation.Channels();
row(4,'Shape','Shape',drop(a,{'window','step','ramp'}));
row(5,'Change (normalized)','Delta',number(a,.005));
row(6,'Sensor event','Sensor',drop(a,{'GNSSLoss','GNSSPositionLoss','GNSSVelocityLoss','GNSSIntermittent','GNSSCorruption','IMU','Magnetometer'}));
u.Sensor.ItemsData=u.Sensor.Items;u.Sensor.Items={'GNSS loss','GNSS position loss','GNSS velocity loss','Intermittent GNSS','GNSS bias','IMU accel offset','Magnetometer bias'};
row(7,'Bias','Bias',number(a,1));
row(8,'Start (s)','Start',number(a,0));row(9,'Duration (s)','Duration',number(a,2));
row(10,'Reconstruction','Estimator',drop(a,{'None','EKF','UKF','Both'}));
row(11,'Forecast horizon (s)','Horizon',number(a,2));row(12,'Monte Carlo pairs','Trials',drop(a,{'0','20','100','500'}));
u.ComputeButton=button(a,'Compute Alternative Flight',true);put(u.ComputeButton,13,[1 2]);
u.Request=label(a,'',white,11);put(u.Request,14,[1 2]);u.Request.WordWrap='on';
u.Request.Text='NEW REQUEST (not computed yet): load a flight, then choose what to change.';
u.Baseline=label(a,'',white,12);put(u.Baseline,15,[1 2]);u.Baseline.WordWrap='on';
q=grid(a,{30},{58,'1x',60,62},card);put(q,16,[1 2]);label(q,'Compare',white,12,'bold');u.Ref=drop(q,{'Immediate parent','Original root flight'});u.Ref.FontSize=12;u.Details=button(q,'Details');u.Refresh=button(q,'Refresh');
u.Tree=uitree(a,'BackgroundColor',ink,'FontColor',white,'FontSize',12);put(u.Tree,17,[1 2]);
u.Summary=label(a,'Select a flight to view results.',white,12);put(u.Summary,18,[1 2]);u.Summary.WordWrap='on';
ctrl=grid(g,{40},{60,66,76,56,68,52,52,62,'1x',155},ink);put(ctrl,4,[1 2]);
for key={'Play','Pause','Resume','Stop','Restart','Back','Next'}
    u.([key{1} 'Button'])=button(ctrl,key{1},strcmp(key{1},'Play'));
end
u.BackButton.Text='−0.1 s';u.NextButton.Text='+0.1 s';u.Speed=drop(ctrl,{'0.25','0.5','1','2','5','10'});u.Speed.Value='1';u.Speed.Tooltip='Playback speed multiplier';
u.Distance=label(ctrl,'',white,12);u.Distance.WordWrap='on';
u.Clock=label(ctrl,'No flight',accent,15,'bold');u.Clock.HorizontalAlignment='center';
% Explicit layout reserves the wider cell for live differences.
put(u.Distance,1,9);put(u.Clock,1,10);
t=grid(g,{4,36},{'1x'},ink);put(t,5,[1 2]);t.RowSpacing=2;t.Padding=[14 0 14 0];
u.Progress=grid(t,{4},{1,'1x'},card);u.Progress.ColumnSpacing=0;
uilabel(u.Progress,'Text','','BackgroundColor',accent);
u.Slider=uislider(t,'Limits',[0 30],'FontColor',mute,'FontSize',11);u.Slider.MinorTicks=[];
u.Status=label(g,'Select and load a flight to begin.',mute);put(u.Status,6,[1 2]);
for ax=[u.Axes u.Plan u.Profile u.Chart]
    set(ax,'Color',ink,'XColor',mute,'YColor',mute,'ZColor',mute,'GridAlpha',.18,'FontSize',11, ...
        'XGrid','on','YGrid','on','ZGrid','on','NextPlot','add');
end
    function row(i,c,key,o)
        l=label(a,c,white,12);put(l,i,1);put(o,i,2);u.(key)=o;u.([key 'Label'])=l;
    end
    function h=drop(p,items)
        h=uidropdown(p,'Items',items,'BackgroundColor',control,'FontColor',white,'FontSize',13);
    end
    function h=number(p,x)
        h=uieditfield(p,'numeric','Value',x,'BackgroundColor',control,'FontColor',white,'FontSize',13);
    end
    function h=button(p,text,primary)
        h=uibutton(p,'Text',text,'BackgroundColor',control,'FontColor',white,'FontSize',12,'FontWeight','bold');
        if nargin>2 && primary,h.BackgroundColor=accent;h.FontColor=ink;end
    end
end
function h=grid(p,r,c,color)
h=uigridlayout(p,[numel(r),numel(c)],'RowHeight',r,'ColumnWidth',c,'Padding',[0 0 0 0],'BackgroundColor',color,'RowSpacing',6,'ColumnSpacing',8);
end
function put(o,i,j)
o.Layout.Row=i;o.Layout.Column=j;
end
function h=label(p,t,c,s,w)
if nargin<4,s=13;end
if nargin<5,w='normal';end
h=uilabel(p,'Text',t,'FontColor',c,'FontSize',s,'FontWeight',w,'Interpreter','none');
end

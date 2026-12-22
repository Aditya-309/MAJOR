function configure(parent,root,S,stage,api)
% Inline configuration dialog: edits remain local until explicit confirmation.
new=strcmp(stage,'New flight');lab=strcmp(stage,'Laboratory');
bg=[.09 .1 .12];g=uigridlayout(parent,[1 2],'ColumnWidth',{'1.25x','1x'},'BackgroundColor',bg);
a=uigridlayout(g,[12 2],'RowHeight',[repmat({30},1,11) {36}],'ColumnWidth',{154,'1x'},'BackgroundColor',bg,'Scrollable','on','RowSpacing',6);
h=uilabel(a,'Text',upper(stage),'FontWeight','bold','FontSize',16,'FontColor',[1 .48 .12]);h.Layout.Column=[1 2];
opt=struct();default=struct();sensors={'GNSS','IMU','Airspeed','Magnetometer'};
if new||lab
    names=cell(1,7);for k=1:7,sc=flightscenario.ScenarioConfig(k);names{k}=sprintf('S%d   %s',k,sc.Name);end
    field('Scenario','Scenario',names,names{1},'Select the frozen JSBSim maneuver.', ...
        {'Steady cruise reference.','Climb to inspect vertical response.','Turning flight with coupled bank and heading.','Multiple control changes in one flight.','Wind disturbance tests ground versus air motion.','Includes a scenario GNSS outage, separate from corruption.','Simulates a control fault. Check actual termination time.'});
    field('Seed','Noise seed',[double(lab) double(intmax('int32'))],20261210,'Integer random-stream identity. Reuse to reproduce nominal noise; not a noise amplitude.',{});
    for k=1:4
        field(sensors{k},[sensors{k} ' (%)'],[0 100],0,[sensors{k} ' additional Block 8 corruption severity (%), not percentage of missing rows. Zero leaves nominal noise.'],{});
    end
    opt.Seed.ValueDisplayFormat='%.0f';
    field('Label','Experiment label',[], 'VYOMAYAN','Descriptive provenance only. The immutable backend ID is separate.',{});
    if new
        field('Workflow','Workflow',{'Generate only','Full pipeline'},'Generate only','Choose the final stage.',{'Register simulated truth and sensors without estimating.','Generate, preprocess and reconstruct with the chosen filters.'});
    else
        field('Span','Duration (s)',[5 300],30,'Requested simulation span. Actual samples can end earlier.',{});
    end
else
    h=uitextarea(a,'Editable','off','Value',{['Run   ' S.Run],['Preprocessing   ' S.PP],stage});h.Layout.Column=[1 2];h.Layout.Row=[2 4];api.help(h,'Current immutable source. Combined creates a new preprocessing revision.',{});
end
if ~strcmp(stage,'Preprocess') && ~lab
    field('Estimator','Estimator',{'Both','EKF','UKF'},'Both','15 states. Not used for generation only.',{'Run both chains on the same source.','Extended Kalman filter: local linearization.','Unscented Kalman filter: propagate sigma points.'});
end
if isfield(opt,'Estimator')
    a.RowHeight=[repmat({30},1,12) {36}];
    field('Smoothing','Smoothing',{'Forward only','Full flight'},'Forward only','Use the existing offline smoother only when explicitly requested.', ...
        {'Backend default. No backward history will be shown.','Use later measurements to revise earlier states. Memory limits may prevent smoothing; never used as forecast input.'});
end
if new,opt.Workflow.ValueChangedFcn=@toggle;toggle();end
button('Use Defaults','Restore visible inputs; do not run.',@reset);
button('Cancel','Discard this draft without publishing.',@()api.go('Home','Command centre'));
h=button('Review request  →','Validate and review before publishing.',@submit);h.Layout.Column=[1 2];h.BackgroundColor=[1 .47 .11];h.FontColor=[.06 .06 .06];
if new||lab
    c=noisemodels.SensorNoiseConfig();text={'NOMINAL NOISE   /   READ ONLY','0% extra is not noiseless. Sigma means standard deviation. Units follow each parameter.',''};
    for k=1:numel(sensors)
        part=c.(sensors{k});text{end+1}=upper(sensors{k}); %#ok<AGROW>
        for key=fieldnames(part)',text{end+1}=['    ' regexprep(strrep(key{1},'_','  '),'([a-z])([A-Z])','$1 $2') '   :   ' mat2str(part.(key{1}),7)];end %#ok<AGROW>
        text{end+1}=''; %#ok<AGROW>
    end
    if lab,text=[{'Laboratory: the seed and corruption apply to regenerated sensors, not simulated truth.'} text];end
else
    text=vyom.ui.limits();
end
h=uitextarea(g,'Value',text,'Editable','off','FontSize',13);api.help(h,'Read-only model parameters or interpretation limits. No coefficient overrides.',{});
    function field(key,title,choices,initial,desc,tips)
        l=uilabel(a,'Text',title,'FontColor','w','Tooltip',desc);
        if iscell(choices),w=uidropdown(a,'Items',choices);
        elseif isempty(choices),w=uieditfield(a,'text');
        else,w=uieditfield(a,'numeric','Value',initial,'Limits',choices);
        end
        w.Tag=key;w.Value=initial;opt.(key)=w;default.(key)=initial;api.help(w,[l.Text ': ' desc],tips);
    end
    function btn=button(name,tip,fn),btn=uibutton(a,'Text',name,'ButtonPushedFcn',@(~,~)fn());api.help(btn,tip,{});end
    function toggle(varargin)
        opt.Estimator.Enable=strcmp(opt.Workflow.Value,'Full pipeline');opt.Smoothing.Enable=opt.Estimator.Enable;
    end
    function reset(),for f=fieldnames(opt)',opt.(f{1}).Value=default.(f{1});end;if new,toggle();end,end
    function submit()
        try
            req=struct('Stage',stage,'Run',S.Run,'PP',S.PP,'Selection','Both');
            if isfield(opt,'Estimator'),req.Selection=opt.Estimator.Value;end
            if new||lab
                assert(opt.Seed.Value==fix(opt.Seed.Value),'Use an integer seed.');assert(~isempty(strtrim(opt.Label.Value)),'Enter a label.');
                cfg.ScenarioSelector=find(strcmp(names,opt.Scenario.Value));cfg.NoiseSeed=opt.Seed.Value;cfg.ExperimentLabel=opt.Label.Value;
                for j=1:4,cfg.Corruption.(sensors{j})=opt.(sensors{j}).Value;end
                req.Config=cfg;req.Run='';req.PP='';if lab,req.Span=opt.Span.Value;else,req.Stage=opt.Workflow.Value;end
            else
                assert(~isempty(S.Run),'Choose a registered flight first.');if strcmp(stage,'Estimate'),assert(~isempty(S.PP),'Choose a preprocessing revision first.');else,req.PP='';end
            end
            summary={['Operation   /   ' req.Stage]};
            if new||lab
                summary=[summary {opt.Scenario.Value,['Label: ' cfg.ExperimentLabel],sprintf('Noise seed: %.0f',cfg.NoiseSeed),'Additional corruption (nominal noise still applies):'}];
                summary=[summary cellfun(@(s)sprintf('%s   %g%%',s,cfg.Corruption.(s)),sensors,'UniformOutput',false)];
                if lab,summary{end+1}=sprintf('Requested span: %g s',req.Span);end
            else
                summary{end+1}=['Source: ' req.Run];if ~isempty(req.PP),summary{end+1}=['Revision: ' req.PP];end
            end
            if ismember(req.Stage,{'Full pipeline','Combined','Estimate'})
                req.Smooth=strcmp(opt.Smoothing.Value,'Full flight');
                summary{end+1}=['Reconstruction: ' req.Selection '   /   ' opt.Smoothing.Value];
            end
            api.run(req.Stage,summary,@()vyom.ui.pipeline(root,req,api.progress));
        catch err
            api.say(err.message,true);
        end
    end
end

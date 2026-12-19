function report=RefinementTests()
%REFINEMENTTESTS C12-05. Separate native trigger sensitivity from convergence.
% A common experiment needs the same event times, not just the same XML.
% No truncation around the position reset. All thresholds fixed pre-test.
steps=[.01 .005 .0025];
c=struct('Selector',1,'Registered',false,'End',25);
e=simulation.Event('Aileron',20,.005,'window',2);
init='';expected=[.01 2 20 22];tracks=cell(3,2);
for mode={'native','controlled'}
    c.Refinement=mode{1};sync=strcmp(mode{1},'controlled');
    for j=1:3
        c.Dt=steps(j);
        for k=1:2
            ev=[];if k==2,ev=e;end
            [~,T,h]=simulation.Flight(c,ev);
            input=fileread(fullfile(h.Work,'Init.xml'));
            if isempty(init),init=input;end
            assert(strcmp(init,input) && all(isfinite([T.P T.V T.Q T.U]),'all'));
            assert(max(abs(vecnorm(T.Q,2,2)-1))<1e-10);
            assert(numel(T.Time_s)==round(25/c.Dt)+1 && max(abs(T.Time_s-(0:c.Dt:25)'))<1e-8);
            raw=fileread(fullfile(h.Work,'engine.txt'));
            tokens=regexp(raw,'(EngineStart|InitialTrim|B12_1_on|B12_1_off)[^\r\n]*?(?:time|at|:|=)\D{0,10}(\d+\.?\d*)','tokens','ignorecase');
            order={'EngineStart','InitialTrim','B12_1_on','B12_1_off'};
            assert(isequal(cellfun(@(x)x{1},tokens,'UniformOutput',false),order(1:2*k)),'Unexpected engine event order');
            times=cellfun(@(x)str2double(x{2}),tokens);
            if sync,assert(max(abs(times-expected(1:2*k)))<1e-8,'Event clocks differ');end
            [jump,i]=max(vecnorm(diff(T.P),2,2));
            assert(jump>100 && abs(T.Time_s(i+1)-times(2))<c.Dt+1e-8);
            fprintf('C12 %s dt=%g case=%d event=%s jump_t=%.9g dP=%.7g dH=%.7g dV=%.7g dAtt=%.7g\n', ...
                mode{1},c.Dt,k,mat2str(times,10),T.Time_s(i+1),jump,-diff(T.Anchor.Altitude_m+T.P(i:i+1,3)), ...
                norm(diff(T.V(i:i+1,:))),2*acos(min(1,abs(T.Q(i,:)*T.Q(i+1,:)'))));
            report.(mode{1}).Events{j,k}=times;
            report.(mode{1}).Work{j,k}=h.Work;
            tracks{j,k}=T;
        end
        p=tracks{j,1};q=tracks{j,2};simulation.CheckReplay(p,q,20-1e-8);
        change=find(abs(q.U(:,1)-p.U(:,1))>1e-8);
        assert(max(abs(q.U(change,1)-p.U(change,1)-.005))<1e-8);
        assert(max(abs(q.U(:,5:7)-p.U(:,5:7)),[],'all')<1e-8);
        fprintf('C12 command first/return %.9g %.9g\n',q.Time_s(change(1)),q.Time_s(change(end)+1));
    end
    pairs=[1 2;2 3;1 3];results=zeros(3,2,10);
    for j=1:3
        i=pairs(j,1);l=pairs(j,2);
        for k=1:2
            a=tracks{i,k};b=tracks{l,k};d=simulation.CompareTrajectories(a,b);
            assert(numel(d.Time_s)==numel(a.Time_s) && abs(d.EndTime-25)<1e-8);
            v=vecnorm(d.Velocity,2,2);r=d.Attitude_rad;
            [vm,iv]=max(v);[rm,ir]=max(r);
            fprintf('C12 %s %.4g/%.4g k%d n%d max@time/end P %.8g@%.6g/%.8g V %.7g@%.6g/%.7g A %.7g@%.6g/%.7g\n', ...
                mode{1},steps(i),steps(l),k,numel(d.Time_s),d.Maximum,d.PeakTime,d.Final,vm,d.Time_s(iv),v(end),rm,d.Time_s(ir),r(end));
            results(j,k,1:9)=[d.Maximum d.PeakTime d.Final vm d.Time_s(iv) v(end) rm d.Time_s(ir) r(end)];
            if k==1,base=d.Delta;else
                effect=vecnorm(d.Delta-base,2,2);[peak,ip]=max(effect);
                fprintf('C12 differential max=%.8g t=%.6g endpoint=%.8g\n',peak,d.Time_s(ip),effect(end));
                results(j,k,10)=effect(end);
            end
        end
    end
    report.(mode{1}).Results=results;
    if sync
        assert(all(results(:,:,1)<1,'all') && all(results(:,2,10)<.02));
        assert(all(results(2,:,[1 4 7])<results(1,:,[1 4 7]),'all') && results(2,2,10)<results(1,2,10),'No refinement trend');
    end
end
report.NativePass=report.native.Results(1,2,1)<1;
fprintf('C12 controlled PASS | original native <1 m verdict=%d (separate)\n',report.NativePass);
end

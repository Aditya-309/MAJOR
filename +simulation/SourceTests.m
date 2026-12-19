function ids=SourceTests()
%SOURCETESTS C12-06: inspect both registered sources independently, no display interpolation.
ids=cell(1,2);runs={'Run_001_20261211_213056','Run_001_20261213_205518'};
for j=1:2
    id=runs{j};
    g=load(simulation.SafePath('read','Runs',id,'GroundTruth','GroundTruthTelemetry.mat'),'GroundTruth');
    a=simulation.Track(g.GroundTruth);b=simulation.CreateExperiment(id,30);ids{j}=b.ID;
    assert(b.Eligible,jsonencode(b.Validation));
    check=simulation.CheckReplay(a,b.Track,30+1e-8);
    i=find(a.Time_s<=3);t=a.Time_s(i);h=g.GroundTruth.Position.Altitude_m(i);h=h(:);
    assert(max(abs(h-(a.Anchor.Altitude_m-a.P(i,3))))<1e-8);
    [jump,k]=max(vecnorm(diff(a.P(i,:)),2,2));
    xml=fileread(simulation.SafePath('read','Runs',id,'Block7','Script.xml'));
    assert(contains(xml,'simulation/sim-time-sec gt 2 ') && jump>100 && abs(t(k+1)-2)<.02);
    fprintf('C12 %s %s dt=%g N=%d replayMax=%.5g rise=%.7g jump %.9g->%.9g h %.8g->%.8g dNED=%s dV=%.8g dAtt=%.8g\n', ...
        id,b.ID,b.Config.Dt,check.Rows,max(check.MaxAbs),max(h)-h(1),t(k),t(k+1),h(k),h(k+1), ...
        mat2str(diff(a.P(k:k+1,:)),7),norm(diff(a.V(k:k+1,:))),2*acos(min(1,abs(a.Q(k,:)*a.Q(k+1,:)'))));
end
end

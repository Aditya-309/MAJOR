function out=CheckReplay(a,b,until)
%CHECKREPLAY Shared elapsed times strictly before a new intervention, never spliced.
assert(isequal(a.Anchor,b.Anchor),'Simulation:Replay:Origin','Initial geodetic positions differ.');
i=a.Time_s<until; j=b.Time_s<until;
assert(any(i) && isequal(a.Time_s(i),b.Time_s(j)),'Simulation:Replay:Time','Prefix clocks disagree.');
x=[a.P(i,:),a.V(i,:),a.Euler(i,:)]; y=[b.P(j,:),b.V(j,:),b.Euler(j,:)];
assert(all(isfinite([x y]),'all'),'Simulation:Replay:Finite','Invalid prefix.');
out.Rows=nnz(i); out.MaxAbs=max(abs(x-y),[],1);
assert(isequal(a.Rates(i,:),b.Rates(j,:)) && isequal(a.Density(i),b.Density(j)), ...
    'Simulation:Replay:Aux','Body rates or density differ in replay.');
% Identical binary and CSV conversion: allow only roundoff far below sensors.
assert(all(out.MaxAbs<=[1e-6*ones(1,3),1e-8*ones(1,3),1e-10*ones(1,3)]), ...
    'Simulation:Replay:Mismatch','Position, velocity or attitude prefix mismatch.');
end

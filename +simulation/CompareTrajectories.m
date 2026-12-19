function d=CompareTrajectories(a,b)
%COMPARETRAJECTORIES Alternative minus reference, only simultaneous observations.
assert(isequal(a.Anchor,b.Anchor),'Simulation:Compare:Origin','Different NED origins.');
[~,i,j]=intersect(round(a.Time_s,8),round(b.Time_s,8),'stable');
t=a.Time_s(i);
assert(all(abs(t-b.Time_s(j))<=1e-8),'Simulation:Compare:Offset','Clock mismatch.');
assert(~isempty(t) && all(diff(t)>0),'Simulation:Compare:Clock','No common ordered timestamps.');
d.Time_s=t; d.Delta=b.P(j,:)-a.P(i,:); d.Velocity=b.V(j,:)-a.V(i,:);
d.Airspeed=b.Airspeed(j)-a.Airspeed(i);
d.Horizontal=hypot(d.Delta(:,1),d.Delta(:,2)); d.Altitude=-d.Delta(:,3);
d.Vertical=abs(d.Altitude); d.Separation=hypot(d.Horizontal,d.Vertical);
v=a.V(i,1:2); speed=vecnorm(v,2,2); speed(speed<0.1)=nan; u=v./speed;
d.Along=sum(u.*d.Delta(:,1:2),2); d.Cross=u(:,1).*d.Delta(:,2)-u(:,2).*d.Delta(:,1);
x=a.Q(i,:); y=b.Q(j,:); y(sum(x.*y,2)<0,:)=-y(sum(x.*y,2)<0,:);
d.Attitude_rad=4*atan2(vecnorm(x-y,2,2),vecnorm(x+y,2,2));
[d.Maximum,k]=max(d.Separation);d.PeakTime=t(k);d.Final=d.Separation(end);d.EndTime=t(end);
d.Omitted=[numel(a.Time_s),numel(b.Time_s)]-numel(t);
end

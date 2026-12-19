function [P,aux] = PredMotion(x,dt,age,delta)
%PREDMOTION Internal exact turning-velocity integral in the estimator's NED.
% x = [position; velocity; signed track rate; residual ground acceleration].
% Positive rotation takes north toward east. No Euler angle is propagated.
% dt starts at the requested origin, age is elapsed time from the last fix.
% Three inputs: aux is the position Jacobian. With a fourth input (rate
% increment in rad/s), aux instead returns the matched alternate path.
u = dt+age;
w = x(7);
[c,s] = arc(w,u);
v = x(4:6);
P = x(1:3)' + [c*v(1)-s*v(2),s*v(1)+c*v(2),u*v(3)] + (dt.^2/2)*x(8:10)';
if nargout<2
    return
end
if nargin==4
    % Matched perturbation begins at dt=0, never in the observation gap.
    [b,d] = arc(w+delta,dt);
    [e,f] = arc(w,dt);
    vn = cos(w*age)*v(1)-sin(w*age)*v(2);
    ve = sin(w*age)*v(1)+cos(w*age)*v(2);
    aux = P + [(b-e)*vn-(d-f)*ve,(d-f)*vn+(b-e)*ve,zeros(size(dt))];
    return
end
% Exact derivative of the flow from the fix to each output time. Series
% avoid cancellation at small theta, including the straight-line limit.
z = w*u;
small = abs(z)<1e-3;
a = z(~small);
dc = zeros(size(z)); ds = dc;
dc(~small) = (a.*cos(a)-sin(a))./a.^2;
ds(~small) = (a.*sin(a)-2*sin(a/2).^2)./a.^2;
a = z(small);
dc(small) = -a/3+a.^3/30-a.^5/840;
ds(small) = .5-a.^2/8+a.^4/144;
dc = dc.*u.^2; ds = ds.*u.^2;
aux = zeros(3,10,numel(dt));
for i=1:numel(dt)
    B = [c(i) -s(i) 0;s(i) c(i) 0;0 0 u(i)];
    g = [dc(i)*v(1)-ds(i)*v(2);ds(i)*v(1)+dc(i)*v(2);0];
    aux(:,:,i) = [eye(3),B,g,eye(3)*(dt(i)^2/2)];
end
end

function [c,s] = arc(w,u)
z = w*u;
k = ones(size(u));
j = z~=0;
k(j) = sin(z(j)/2)./(z(j)/2);
c = u.*k.*cos(z/2);
s = u.*k.*sin(z/2);
end

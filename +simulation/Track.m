function T = Track(G,a)
%TRACK Local NED in metres, body-to-NED rotation, roll/pitch/yaw in radians.
x=G.Position;
if nargin<2
    a=struct('Latitude_rad',x.Latitude_rad(1),'Longitude_rad',x.Longitude_rad(1),'Altitude_m',x.Altitude_m(1));
end
[n,e,d]=estimation.ConvertLLA2NED(x.Latitude_rad(:),x.Longitude_rad(:),x.Altitude_m(:),a);
T.Anchor=a; T.Time_s=G.Time_s(:); T.P=[n,e,d]; T.Euler=G.Euler_rad;
T.V=zeros(size(T.P)); T.Q=zeros(numel(n),4);
for k=1:numel(n)
    r=T.Euler(k,:);
    C=coordinates.Euler2DCM(r(1),r(2),r(3));
    T.V(k,:)=(C*G.VelocityBody_mps(k,:)')';
    T.Q(k,:)=reshape(coordinates.Euler2Quaternion(r(1),r(2),r(3)),1,4);
end
T.Rates=G.AngularRateBody_radps; T.Density=G.AirDensity_kgpm3(:);
T.Airspeed=nan(size(n)); T.U=nan(numel(n),7);
end

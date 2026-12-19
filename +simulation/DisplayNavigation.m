function p=DisplayNavigation(x,from,to)
%DISPLAYNAVIGATION Reproject NED positions between estimator and truth anchors.
[lat,lon,h]=estimation.ConvertNED2LLA(x(:,1),x(:,2),x(:,3),from);
[n,e,d]=estimation.ConvertLLA2NED(lat,lon,h,to);p=[n(:),e(:),d(:)];
end

function e=Event(kind,start,value,shape,duration)
%EVENT Increment at the requested time. Window removes it; ramp holds final offset.
if nargin<5, duration=0; end
if nargin<4, shape='step'; end
e=struct('Kind',char(kind),'Start',start,'Value',value,'Shape',char(shape),'Duration',duration);
end

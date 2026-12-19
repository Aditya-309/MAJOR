function [names,properties,scale] = Channels()
%CHANNELS User increments are normalized controls or NED wind in m/s.
names={'Aileron','Elevator','Rudder','Throttle','WindN','WindE','WindD'};
properties={'fcs/aileron-cmd-norm','fcs/elevator-cmd-norm','fcs/rudder-cmd-norm', ...
    'fcs/throttle-cmd-norm','atmosphere/wind-north-fps','atmosphere/wind-east-fps', ...
    'atmosphere/wind-down-fps'};
scale=[ones(1,4),0.3048*ones(1,3)];
end

function bounds=LabTiming(u,b,row)
%LABTIMING Common GUI time budget on the selected flight's actual grid.
% A step has no duration. In combined mode a step still needs a sensor window.
mode=u.Mode.Value;dt=b.Config.Dt;
left=round((numel(b.Track.Time_s)-row)*dt,8);
physical=ismember(mode,{'Physical What-If','Combined Experiment'});
sensor=ismember(mode,{'Navigation What-If','Combined Experiment'});
field='';lo=0;hi=left;
if physical
    hi=round(left-3*dt,8);
    if ~strcmp(u.Shape.Value,'step')
        field='Duration';lo=4*dt;
    end
end
if sensor
    field='Duration';kind=u.Sensor.Value;
    if startsWith(kind,'GNSS'),spacing=.1;elseif strcmp(kind,'IMU'),spacing=.01;else,spacing=.02;end
    lo=max(lo,spacing);
    % A sensor window must end strictly inside the record. A permanent
    % command only reserves ticks for the command, not for the sensor end.
    if ~physical || strcmp(u.Shape.Value,'step'),hi=round(left-dt,8);end
end
if strcmp(mode,'Future Prediction')
    field='Horizon';lo=.1;hi=min(left,5);
end
room=hi>=lo && (~physical || left>=round(3*dt,8));
bounds=struct('Field',field,'Minimum',lo,'Maximum',hi,'Room',room,'Remaining',left);
end

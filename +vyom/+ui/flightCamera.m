function ctl=flightCamera(ax,refresh)
% Pointer ownership lasts only while Flight View is mounted. Geometry stays in LabScene.
fig=ancestor(ax,'figure');origin=[];panMode=false;
props={'WindowScrollWheelFcn','WindowButtonDownFcn','WindowButtonMotionFcn','WindowButtonUpFcn'};
prior=get(fig,props);callbacks={@wheel,@down,@move,@up};
attached=false;attach();
ctl=struct('release',@release,'attach',@attach,'magnify',@magnify,'orbit',@orbit,'shift',@shift,'capture',@capture,'restore',@restore);
    function attach()
        if attached,return;end
        prior=get(fig,props);set(fig,props,callbacks);attached=true;
    end
    function yes=over()
        box=getpixelposition(ax,true);p=fig.CurrentPoint;
        yes=strcmp(ax.Parent.Visible,'on')&&all(p>=box(1:2))&&all(p<=box(1:2)+box(3:4))&&isempty(findall(fig,'Tag','ScreenGuide'));
    end
    function wheel(~,e)
        if over(),magnify(1.12^max(-8,min(8,-e.VerticalScrollCount)));end
    end
    function down(~,~)
        origin=[];if ~over(),return;end
        origin=fig.CurrentPoint;panMode=strcmp(fig.SelectionType,'extend')||any(strcmp(fig.CurrentModifier,'shift'));
    end
    function move(~,~)
        if isempty(origin),return;end
        delta=fig.CurrentPoint-origin;origin=fig.CurrentPoint;
        if panMode,shift(delta);else,orbit(delta*.32);end
    end
    function up(~,~),origin=[];end
    function magnify(factor)
        ax.CameraViewAngle=max(.002,min(110,ax.CameraViewAngle/factor));refresh();
    end
    function orbit(delta)
        v=ax.View+delta;v(2)=max(-89.9,min(89.9,v(2)));target=ax.CameraTarget;angle=ax.CameraViewAngle;
        view(ax,v);ax.CameraTarget=target;ax.CameraViewAngle=angle;refresh();
    end
    function shift(delta)
        % Translate eye and target in screen axes, not fixed world X/Y.
        ratio=ax.DataAspectRatio;ray=(ax.CameraTarget-ax.CameraPosition)./ratio;
        right=cross(ray,ax.CameraUpVector./ratio);updir=cross(right,ray);
        if norm(right)==0||norm(updir)==0,return;end
        unit=2*norm(ray)*tand(ax.CameraViewAngle/2)/max(1,ax.InnerPosition(4));
        offset=-unit*ratio.*(delta(1)*right/norm(right)+delta(2)*updir/norm(updir));
        eye=ax.CameraPosition;target=ax.CameraTarget;
        set(ax,'CameraPosition',eye+offset,'CameraTarget',target+offset);
    end
    function state=capture()
        state=struct('XLim',ax.XLim,'YLim',ax.YLim,'ZLim',ax.ZLim,'CameraTarget',ax.CameraTarget, ...
            'CameraPosition',ax.CameraPosition,'CameraUpVector',ax.CameraUpVector,'CameraViewAngle',ax.CameraViewAngle);
    end
    function restore(state)
        set(ax,state);refresh();
    end
    function release()
        if attached&&isvalid(fig),set(fig,props,prior);end
        origin=[];attached=false;
    end
end

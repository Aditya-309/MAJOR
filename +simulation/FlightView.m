function node=FlightView(ax,color,outline)
%FLIGHTVIEW Clean display glyph, fully opaque. Body X forward, Y right, Z down.
% A DISPLAY SYMBOL only: centred on its geometric origin so the plotted
% trajectory point is never displaced; physical span is reported by the scene.
node=hgtransform('Parent',ax);
% Fuselage: smooth elliptical sections, centred (length ~7.0 m).
x=[-3.48 -3.08 -0.28 1.47 1.97 2.87 3.20 3.47];
y=[.07 .16 .54 .58 .52 .48 .26 .02];z=[.11 .17 .65 .68 .46 .38 .25 .03];
t=linspace(0,2*pi,15)';
surface(node,ones(size(t))*x,cos(t)*y,sin(t)*z,'FaceColor',color, ...
    'EdgeColor','none','FaceAlpha',1,'HandleVisibility','off');
% High wing (span 10.76 m), horizontal stabilizer, vertical fin: clean plates.
for sign=[-1 1]
    plate([1.25 .55 -.55; -.35 .55 -.55; -.35 5.38 -.42; 1.25 5.38 -.42],sign); % high wing
    plate([-2.90 .35 .05; -3.80 .35 .05; -3.80 1.95 .05; -2.90 1.95 .05],sign); % stabilizer
end
patch('Parent',node,'Vertices',[-3.00 0 .15; -3.85 0 .15; -3.72 0 -1.30; -3.05 0 -1.05], ...
    'Faces',1:4,'FaceColor',color,'EdgeColor',outline,'LineWidth',.7,'FaceAlpha',1,'HandleVisibility','off'); % fin
    function plate(v,sign)
        v(:,2)=sign*v(:,2);
        patch('Parent',node,'Vertices',v,'Faces',1:4,'FaceColor',color, ...
            'EdgeColor',outline,'LineWidth',.7,'FaceAlpha',1,'HandleVisibility','off');
    end
end

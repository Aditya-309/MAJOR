function g=graphTools(parent,ax,api,explain,reset,scale)
% Native axes gestures plus keyboard-reachable equivalents.
g=uigridlayout(parent,[1 6],'ColumnWidth',{'1x','1x','1x','1x','1.9x','1x'},'BackgroundColor',[.08 .09 .11],'Padding',0,'ColumnSpacing',5);
if nargin<6,scale=@(factor)zoom(ax,factor);end
button('Zoom +','Magnify about the centre without resampling.',@()scale(1.4));
button('Zoom −','Widen the displayed range.',@()scale(1/1.4));
button('Pan','Toggle drag-to-pan. Turn off to restore default interaction.',@()pan(ax));
button('Reset','Restore the original camera or limits.',reset);
button('Explain this graph','Read the legend, units, interpretation and limitations.',@describe);
button('Export','Save this plot as PNG or vector PDF outside protected data.',@savePlot);
    function button(s,tip,fn)
        h=uibutton(g,'Text',s,'ButtonPushedFcn',@(~,~)call(fn));api.help(h,tip,{});
    end
    function call(fn)
        try
            fn();
        catch err
            api.say(err.message,true);
        end
    end
    function describe()
        text=explain;if isa(text,'function_handle'),text=text();end
        uialert(ancestor(parent,'figure'),text,'How to read this graph','Icon','info');
    end
    function savePlot()
        [f,p]=uiputfile({'*.png';'*.pdf'},'Export graph');if isequal(f,0),return;end
        folder=char(java.io.File(p).getCanonicalPath());base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
        for path={base,fullfile(fileparts(base),'MAJOR_ARCHIVE'),simulation.SafePath('model')}
            assert(~startsWith(lower([folder filesep]),lower([path{1} filesep])),'Choose a folder outside the project, archive or simulator.');
        end
        target=fullfile(folder,f);assert(~isfile(target),'Use a new filename.');exportgraphics(ax,target,'BackgroundColor',[.075 .083 .102]);assert(isfile(target),'Export did not produce a file.');api.say(['Saved ' target]);
    end
end

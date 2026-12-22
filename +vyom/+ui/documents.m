function documents(parent,root,api)
%DOCUMENTS Read-only System reader. Only this catalogue supplies file names.
catalogue={
    'VYOMAYAN user manual', 'BLOCK13_MANUAL',      'Application operation and guidance.'
    'Flight Laboratory manual', 'BLOCK12_USER_MANUAL', 'Simulation and flight laboratory controls.'
    'Known limitations',    'KNOWN_LIMITATIONS',   'Scientific and operational constraints.'
    'State estimation',     'STATE_ESTIMATION',    'State estimation methodology.'
    'Scientific validation','VALIDATION',          'Backend validation scope and status.'};
names=catalogue(:,1)'; files=strcat(catalogue(:,2),'.md');
parent.RowHeight={34,'1x'};
pick=uidropdown(parent,'Items',names,'Tag','Document','ValueChangedFcn',@show);
api.help(pick,'Choose a local document. Underlined references open here.',catalogue(:,3)');
view=uihtml(parent,'Tag','Document reader','HTMLEventReceivedFcn',@follow);
api.help(view,'Read-only. Scroll down to read more. Only references in this collection can open.',{});
show();
    function follow(~,event)
        if ~strcmp(event.HTMLEventName,'OpenDocument'), return; end
        n=event.HTMLEventData;
        if ~isnumeric(n)||~isscalar(n)||~ismember(n,1:numel(names)), return; end
        pick.Value=names{n}; show();
    end
    function show(varargin)
        n=find(strcmp(names,pick.Value),1);
        path=fullfile(root,'docs','knowledge',files{n});
        try
            text=fileread(path,'Encoding','UTF-8');
            if isempty(strtrim(text)), error('vyom:EmptyDocument','Empty document.'); end
        catch
            msg=[names{n} ' is unavailable. Check the local documentation installation.'];
            text=['# ' names{n} newline '> ' msg];
            api.say(msg,true);
        end
        view.HTMLSource=page(render(text,files));
    end
end

function html=render(text,files)
% Small Markdown subset used by the local manuals. No raw HTML passthrough.
lines=splitlines(string(text)); count=numel(lines);
blocks=strings(count,1); i=1;
while i<=count
    start=i; line=strtrim(char(lines(i))); i=i+1;
    if isempty(line), continue; end
    heading=regexp(line,'^(#{1,6})\s+(.+)$','tokens','once');
    item=regexp(line,'^([-+*]|\d+\.)\s+(.+)$','tokens','once');
    if startsWith(line,'```')
        while i<=count && ~startsWith(strtrim(lines(i)),"```"), i=i+1; end
        blocks(start)="<pre><code>"+escape(join(lines(start+1:i-1),newline))+"</code></pre>";
        i=i+1;
    elseif ~isempty(heading)
        tag="h"+numel(heading{1});
        blocks(start)="<"+tag+">"+inlineText(heading{2},files)+"</"+tag+">";
    elseif startsWith(line,'|') && i<=count && ...
            ~isempty(regexp(char(lines(i)),'^\s*\|(?:\s*:?-+:?\s*\|)+\s*$','once'))
        blocks(start)="<table><thead>"+row(line,'th',files)+"</thead><tbody>";
        i=i+1;
        while i<=count && startsWith(strtrim(lines(i)),"|")
            blocks(i)=row(strtrim(char(lines(i))),'td',files); i=i+1;
        end
        blocks(i-1)=blocks(i-1)+"</tbody></table>";
    elseif ~isempty(item)
        ordered=endsWith(item{1},'.'); tag="ul";
        if ordered, tag="ol"; end
        blocks(start)="<"+tag+">";
        while true
            value="";
            if ordered, value=" value="""+item{1}(1:end-1)+""""; end
            body=string(item{2});
            while i<=count && ~isempty(regexp(char(lines(i)),'^\s+\S','once')) && ...
                    isempty(regexp(char(lines(i)),'^\s+([-+*]|\d+\.)\s','once'))
                body=body+" "+strtrim(lines(i)); i=i+1;
            end
            blocks(i-1)=blocks(i-1)+"<li"+value+">"+inlineText(body,files)+"</li>";
            if i>count, break; end
            item=regexp(strtrim(char(lines(i))),'^([-+*]|\d+\.)\s+(.+)$','tokens','once');
            if isempty(item)||ordered~=endsWith(item{1},'.'), break; end
            i=i+1;
        end
        blocks(i-1)=blocks(i-1)+"</"+tag+">";
    elseif startsWith(line,'>') || ~isempty(regexpi(line,'^\**(warning|caution|important|owner retest|candidate only|owner acceptance)\>','once'))
        blocks(start)="<aside>"+inlineText(regexprep(line,'^>\s*',''),files)+"</aside>";
    else
        blocks(start)="<p>"+inlineText(line,files)+"</p>";
    end
end
html=join(blocks,'');
end

function out=row(line,tag,files)
cells=split(string(line(2:end-1)),'|');
for k=1:numel(cells)
    cells(k)="<"+tag+">"+inlineText(strtrim(cells(k)),files)+"</"+tag+">";
end
out="<tr>"+join(cells,'')+"</tr>";
end

function out=inlineText(text,files)
% Tokenize before escaping; never interpolate source text into attributes.
text=char(text);
pattern='`[^`]+`|\[[^\]]+\]\([^)]+\)|\*\*[^*]+\*\*|\*[^*]+\*|(?<!\w)_[^_]+_(?!\w)';
[first,last]=regexp(text,pattern);
out=""; pos=1;
for k=1:numel(first)
    out=out+escape(text(pos:first(k)-1));
    token=text(first(k):last(k)); pos=last(k)+1;
    inner=token(2:end-1);
    if token(1)=='`'
        out=out+"<code>"+escape(inner)+"</code>";
    elseif token(1)=='['
        cut=strfind(inner,']('); cut=cut(1);
        label=escape(inner(1:cut-1));
        index=find(strcmp(files,inner(cut+2:end)),1);
        if ~isempty(index)
            label="<button data-doc="""+index+""">"+label+"</button>";
        end
        out=out+label;
    elseif startsWith(token,'**')
        label=inlineText(token(3:end-2),files);
        if contains(label,"T12-10 FAIL"), label="<mark>"+label+"</mark>"; end
        out=out+"<strong>"+label+"</strong>";
    else
        out=out+"<em>"+escape(inner)+"</em>";
    end
end
out=out+escape(text(pos:end));
end

function s=escape(s)
s=replace(string(s),["&","<",">","""","'"],["&amp;","&lt;","&gt;","&quot;","&#39;"]);
end

function source=page(body)
% Fixed bridge sends only a catalogue index. No URLs or external resources.
source=join(["<html lang='en'><head><meta charset='utf-8'><style>"
    "body{background:#16191e;color:#dce3eb;margin:0;font:15px/1.55 'Segoe UI',sans-serif;overflow-y:auto;overflow-wrap:anywhere}"
    "main{max-width:960px;margin:auto;padding:16px clamp(14px,4vw,48px) 40px}"
    "h1,h2,h3,h4,h5,h6{line-height:1.25;color:#f1f5fa;margin:1.3em 0 .5em}"
    "h1{font-size:26px;padding-bottom:12px;border-bottom:1px solid #414951;margin:0 0 16px}"
    "h2{font-size:21px;color:#64e2ba}h3{font-size:18px}p,ol,ul{margin:0 0 14px}"
    "strong{color:#fff}mark{color:#ffc48c;background:#422b18}li{margin-bottom:8px}li::marker{color:#64e2ba;font-weight:bold}"
    "code{font:14px/1.5 Consolas,monospace;background:#262e37;color:#c5e9ff;padding:1px 4px}"
    "pre{white-space:pre-wrap;background:#0c0e11;padding:14px}pre code{background:none;padding:0}"
    "aside{border-left:4px solid #ff862f;background:#35281e;color:#ffe1c5;padding:12px 16px;margin-bottom:16px}"
    "table{width:100%;border-collapse:collapse;font-size:14px;margin-bottom:18px}"
    "th,td{border:1px solid #414951;text-align:left;padding:8px;vertical-align:top}th{background:#29343d;color:#fff}"
    "tr:nth-child(even){background:#1e242b}button{background:none;border:0;padding:0;color:#64e2ba;cursor:pointer;font:inherit;text-decoration:underline}"
    "button:hover,button:focus{color:white;outline:1px solid #64e2ba}::-webkit-scrollbar{width:11px}::-webkit-scrollbar-thumb{background:#697785}"
    "</style><script>function setup(c){window.scrollTo(0,0);document.querySelectorAll('button[data-doc]').forEach(b=>{"
    "b.onclick=()=>c.sendEventToMATLAB('OpenDocument',Number(b.dataset.doc));});}</script></head>"
    "<body><main>";body;"</main></body></html>"],newline);
end

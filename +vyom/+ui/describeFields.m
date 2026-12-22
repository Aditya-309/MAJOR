function text=describeFields(value)
% Convert existing request fields to labels without editing backend values.
if isstruct(value)
    parts={};
    for i=1:numel(value)
        for key=fieldnames(value)'
            name=regexprep(strrep(key{1},'_',' '),'([a-z])([A-Z])','$1 $2');
            parts{end+1}=[name ': ' vyom.ui.describeFields(value(i).(key{1}))]; %#ok<AGROW>
        end
    end
    text=strjoin(parts,'  •  ');
elseif islogical(value)&&isscalar(value)
    flags={'off','on'};text=flags{1+double(value)};
elseif isnumeric(value)||islogical(value)
    text=mat2str(value,15);
elseif iscell(value)
    text=strjoin(cellfun(@vyom.ui.describeFields,value,'UniformOutput',false),', ');
else
    text=char(join(string(value),', '));
end
end

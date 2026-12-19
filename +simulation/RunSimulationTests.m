function report=RunSimulationTests()
%RUNSIMULATIONTESTS Candidate acceptance, requires registered local fixtures.
% Run the external SHA-256 guard before and after. This does not self-approve.
root=fileparts(fileparts(mfilename('fullpath')));addpath(root);
d=dir(fullfile(root,'+simulation','*.m'));report.Findings=0;
for i=1:numel(d)
    [~,name]=fileparts(d(i).name);file=fullfile(d(i).folder,d(i).name);
    resolved=which(['simulation.' name],'-all');assert(isscalar(resolved) && strcmpi(resolved{1},file));
    q=checkcode(file,'-id'); report.Findings=report.Findings+numel(q);
    fprintf('CHECK %s: %d %s\n',d(i).name,numel(q),strjoin({q.id}));
end
fprintf('B12 checkcode %d files, %d findings\n',numel(d),report.Findings);
text=evalc('results=runtests(which(''simulation.CoreTests''));');
rows=splitlines(string(text));disp(rows(contains(rows,'B12 ')));
report.Core=table(string({results.Name})',[results.Passed]',[results.Failed]',[results.Incomplete]', ...
    'VariableNames',{'Case','Passed','Failed','Incomplete'});
disp(report.Core);
fprintf('B12 core passed=%d failed=%d incomplete=%d\n',sum([results.Passed]),sum([results.Failed]),sum([results.Incomplete]));
if any([results.Incomplete]),error('Simulation:Tests:Incomplete','An incomplete core test requires investigation.');end
for item={'NavTests','IntegrationTests','PredTests'}
    name=item{1};clock=tic;fn=str2func(['simulation.' name]);
    output=evalc('value=fn();');lines=splitlines(string(output));disp(lines(startsWith(lines,{'B12 ','PASS '})));
    report.(name)=value;fprintf('B12 %s finished in %.3f s\n',name,toc(clock));
end
report.AllCorePassed=all([results.Passed]);
if ~report.AllCorePassed,fprintf('B12 NOT ACCEPTED: inspect failed core checks.\n');end
end

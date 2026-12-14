function findings=verifyPositionStatic(root)
files=dir(fullfile(root,'*.m')); findings=table();
for k=1:numel(files)
    issues=checkcode(fullfile(files(k).folder,files(k).name),'-id');
    for j=1:numel(issues)
        findings=[findings;table(string(files(k).name),issues(j).line,string(issues(j).id),string(issues(j).message), ...
            'VariableNames',{'file','line','id','message'})]; %#ok<AGROW>
    end
end
if ~isempty(findings)
    safeStudyTable(findings,fullfile(root,'verification','static_analysis.csv'));
    assert(~any(findings.id=="PARSE"),'Position:Syntax','MATLAB syntax errors remain.');
end
fprintf('Static MATLAB analysis completed on %d files.\n',numel(files));
end

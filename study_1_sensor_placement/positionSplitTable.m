function rows=positionSplitTable(plan,names)
rows=table();
for f=1:numel(plan)
    role=repmat("TRAIN",numel(names),1);
    role(plan(f).validation)="VALIDATION"; role(plan(f).test)="TEST";
    rows=[rows;table(repmat(f,numel(names),1),names(:),role, ...
        'VariableNames',{'fold','subject','role'})]; %#ok<AGROW>
end
end

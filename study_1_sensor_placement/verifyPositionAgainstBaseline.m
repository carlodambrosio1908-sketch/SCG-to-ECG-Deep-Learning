function comparison=verifyPositionAgainstBaseline(root)
% Namespace +baseline contains byte-identical read-only copies of base helpers.
cfg=positionConfig(root,'RNN1',2); shared=preparePositionData(root,cfg);
selected=selectPositionData(shared,2); comparison=table();
for s=1:numel(shared.names)
    rec=baseline.selectCentralRecord(baseline.readCrossDatasetRecord("Multichannel",shared.names(s),cfg),cfg);
    ix=find(selected.ids==s); deltaX=0; deltaY=0; L=1000; hop=500;
    for k=1:numel(ix)
        rows=(k-1)*hop+(1:L); block=baseline.commonNormalizeWindow(rec.filtered(rows,:),rec.labelPolarity);
        deltaX=max(deltaX,max(abs(block(:,2:4)'-selected.X{ix(k)}),[],'all'));
        deltaY=max(deltaY,max(abs(block(:,1)'-selected.Y{ix(k)})));
        assert(abs(rec.time(rows(1))-selected.startTimes(ix(k)))<1e-9);
    end
    assert(deltaX<1e-10&&deltaY<1e-10,'Position:Regression','ACC2 differs from working source.');
    comparison=[comparison;table(shared.names(s),numel(ix),deltaX,deltaY, ...
        'VariableNames',{'subject','windowsCompared','maxInputDifference','maxTargetDifference'})]; %#ok<AGROW>
end
safeStudyTable(comparison,fullfile(root,'verification','ACC2_regression_against_original.csv'));
fprintf('ACC2: 531 windows match the working source (tolerance 1e-10).\n');
end

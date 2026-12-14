function layers=maioranaRNN1Layers(C,hiddenUnits)
% Blocco RNN1 copiato dalla copia Maiorana fornita. Solo SCG, C=3.
if nargin<2, hiddenUnits=24; end
layers=[
    sequenceInputLayer(C)
    bilstmLayer(hiddenUnits)
    reluLayer
    dropoutLayer(0.5)
    fullyConnectedLayer(1)
    regressionLayer
    ];
end

function layers=mixedLayers(network)
% Same BiLSTM/ReLU/dropout/FC bodies as the working networks; one DV input.
network=string(network);
if network=="RNN1"
 layers=[sequenceInputLayer(1);bilstmLayer(24);reluLayer;dropoutLayer(.5); ...
  fullyConnectedLayer(1);regressionLayer];
elseif network=="RNN2"
 layers=[sequenceInputLayer(1);bilstmLayer(64,'OutputMode','sequence');dropoutLayer(.20); ...
  bilstmLayer(32,'OutputMode','sequence');reluLayer;fullyConnectedLayer(16);reluLayer; ...
  dropoutLayer(.10);fullyConnectedLayer(1);regressionLayer];
elseif network=="RNN3"
 layers=[sequenceInputLayer(1);bilstmLayer(64,'OutputMode','sequence');reluLayer; ...
  bilstmLayer(32,'OutputMode','sequence');reluLayer;fullyConnectedLayer(16);reluLayer; ...
  dropoutLayer(.10);fullyConnectedLayer(1);regressionLayer];
else, error('Mixed:Network','Unknown network.');
end
end

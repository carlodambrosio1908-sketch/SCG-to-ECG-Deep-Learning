function layers=intraNetworkLayers(network,C)
assert(C>=3&&mod(C,3)==0,'Position:Axes','Tre assi SCG per ogni accelerometro.');
network=string(network);
if network=="RNN1"
    layers=maioranaRNN1Layers(C,24);
else
    layers=deep631Layers(network,C);
end
end

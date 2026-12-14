function layers=intraNetworkLayers(network,C)
assert(C==3,'Intra:Axes','Sono ammessi solo i tre assi di ACC2.');
network=string(network);
if network=="RNN1"
    layers=maioranaRNN1Layers(C,24);
else
    layers=deep631Layers(network,C);
end
end

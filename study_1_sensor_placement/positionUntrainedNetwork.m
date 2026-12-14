function net=positionUntrainedNetwork(layers)
% Technical forward pass only. No optimizer, gradients or weight updates.
graph=layerGraph(layers); output=graph.Layers(end);
graph=removeLayers(graph,output.Name);
initialized=dlnetwork(graph);
net=assembleNetwork([initialized.Layers;output]);
end

function [normalized,flat,metadata]=commonNormalizeWindow(block,polarity)
% Predictors use only their own samples. ECG scaling defines the label space.
assert(isnumeric(block)&&size(block,2)>=4&&mod(size(block,2)-1,3)==0&&all(isfinite(block),'all'));
assert(isscalar(polarity)&&any(polarity==[-1 1]));
scale=std(block,[],1); flat=scale<=eps;
scale(flat)=1;
normalized=zeros(size(block));
normalized(:,2:end)=(block(:,2:end)-mean(block(:,2:end),1))./scale(2:end);
baseline=median(block(:,1)); target=(block(:,1)-baseline)*polarity;
targetScale=prctile(abs(target),99);
if targetScale<=eps, flat(1)=true; targetScale=1; end
normalized(:,1)=target/targetScale;
metadata=struct('ecgBaseline',baseline,'ecgScale',targetScale,'ecgPolarity',polarity, ...
    'scgCenter',mean(block(:,2:end),1),'scgScale',scale(2:end));
% No clipping: rare excursions remain visible and the output layer is linear.
end

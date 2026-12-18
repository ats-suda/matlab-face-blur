function regions = localFaceCandidates(photo)
%LOCALFACECANDIDATES Suggest front-facing face regions on this computer.
% Requires Computer Vision Toolbox. The cascade proposes regions without
% identifying people. Confirm, remove, and resize the proposals in the UI.

scale = min(1,1600/max(size(photo,[1 2])));
if min(size(photo,[1 2]))*scale < 20
    regions = zeros(0,5);
    return
end
thumbnail = im2uint8(imresize(photo,scale));
if size(thumbnail,3) == 3
    thumbnail = rgb2gray(thumbnail);
end
detector = vision.CascadeObjectDetector("FrontalFaceCART",MergeThreshold=5);
boxes = double(detector(thumbnail));

% The detector uses [x y width height]; add margin for facial features.
factors = [size(thumbnail,2)/size(photo,2),size(thumbnail,1)/size(photo,1)];
centers = (boxes(:,1:2) + (boxes(:,3:4)-1)/2 - 0.5)./factors + 0.5;
radii = boxes(:,3:4).*[0.64 0.68]./factors;
regions = [centers radii zeros(size(boxes,1),1)];
end

function output = applyFaceBlur(original, regions, strength, method)
%APPLYFACEBLUR Blend blur into manually specified ellipses.
% regions contains one [centerX centerY radiusX radiusY angleDegrees] per
% row, using image pixel coordinates (X right and Y down). Positive angles
% rotate counterclockwise as displayed. An empty 0-by-5 array leaves the
% image unchanged. Input can be uint8 or uint16 grayscale or RGB.

arguments
    original {mustBeA(original,["uint8","uint16"]), mustBeNonempty}
    regions (:,5) double {mustBeFinite}
    strength (1,1) double {mustBeGreaterThanOrEqual(strength,0.15), mustBeLessThanOrEqual(strength,0.80)} = 0.33
    method (1,1) string {mustBeMember(method,["gaussian","defocus"])} = "defocus"
end

if ndims(original) > 3 || ~ismember(size(original,3),[1 3])
    error("FaceBlur:ImageChannels","Use a grayscale or RGB image.");
end
if any(regions(:,3:4) <= 0,"all")
    error("FaceBlur:EllipseSize","Ellipse radii must be positive.");
end

output = original;
for index = 1:size(regions,1)
    center = regions(index,1:2);
    radii = regions(index,3:4);
    angle = regions(index,5);
    cosine = cosd(angle);
    sine = sind(angle);
    extentX = hypot(radii(1)*cosine,radii(2)*sine);
    extentY = hypot(radii(1)*sine,radii(2)*cosine);
    sigma = max(0.55,strength*min(radii));
    margin = ceil(5*sigma);
    x = max(1,floor(center(1)-extentX)-margin) : ...
        min(size(original,2),ceil(center(1)+extentX)+margin);
    y = max(1,floor(center(2)-extentY)-margin) : ...
        min(size(original,1),ceil(center(2)+extentY)+margin);
    if isempty(x) || isempty(y)
        continue
    end

    [dx,dy] = meshgrid(x-center(1),y-center(2));
    along = cosine*dx - sine*dy;
    across = sine*dx + cosine*dy;
    distance = hypot(along/radii(1),across/radii(2));
    weight = smoothTaper(distance,0.36);
    patch = single(original(y,x,:));

    if method == "defocus"
        blurred = softenDefocus(patch,sigma);
    else
        centerWeight = smoothTaper(distance+0.06,0.40);
        strong = imgaussfilt(patch,sigma,Padding="replicate");
        soft = imgaussfilt(patch,0.52*sigma,Padding="replicate");
        blurred = centerWeight.*strong + (1-centerWeight).*soft;
    end
    existing = single(output(y,x,:));
    output(y,x,:) = cast(existing.*(1-weight) + blurred.*weight,"like",original);
end
end

function blurred = softenDefocus(patch,sigma)
% A broad blur does not need fine pixel detail. Reduce the working resolution
% to keep the disk filter responsive on high-resolution photos.
diskRadius = 2*sigma;
factor = min(1,20/diskRadius);
working = patch;
if factor < 1
    working = imresize(working,factor);
end
working = imgaussfilt(working,0.6*sigma*factor,Padding="replicate");
blurred = imfilter(working,fspecial("disk",diskRadius*factor),"replicate");
if factor < 1
    blurred = imresize(blurred,size(patch,[1 2]));
end
end

function weight = smoothTaper(distance,width)
weight = min(1,max(0,(1-distance)/width));
weight = weight.^2 .* (3-2*weight);
end

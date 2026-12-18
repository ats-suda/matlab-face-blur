function tests = testApplyFaceBlur
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
project = fileparts(fileparts(mfilename("fullpath")));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(project));
end

function testEmptyRegionsLeaveImageUnchanged(testCase)
image = stripedImage();
result = applyFaceBlur(image,zeros(0,5));
verifyEqual(testCase,result,image);
end

function testBothMethodsChangeCenterAndPreserveBackground(testCase)
image = repmat(stripedImage(),1,1,3);
regions = [80 60 28 23 0];
for method = ["defocus","gaussian"]
    result = applyFaceBlur(image,regions,0.33,method);
    verifyEqual(testCase,result(1:20,:,:),image(1:20,:,:));
    verifyEqual(testCase,size(result),size(image));
    verifyNotEqual(testCase,result(60,80,:),image(60,80,:));
end
end

function testRotatedEllipseUsesImageCoordinates(testCase)
image = stripedImage();
result = applyFaceBlur(image,[80 60 34 9 90],0.5,"gaussian");
verifyNotEqual(testCase,result(42,80),image(42,80));
verifyEqual(testCase,result(60,98),image(60,98));
end

function testBlurNearEdgePreserves16BitClass(testCase)
image = im2uint16(stripedImage());
result = applyFaceBlur(image,[3 4 19 15 25],0.6,"defocus");
verifyClass(testCase,result,"uint16");
verifyEqual(testCase,size(result),size(image));
verifyNotEqual(testCase,result(4,3),image(4,3));
verifyEqual(testCase,result(end,:),image(end,:));
end

function testInvalidRadiusIsRejected(testCase)
verifyError(testCase,@()applyFaceBlur(stripedImage(),[80 60 0 20 0]), ...
    "FaceBlur:EllipseSize");
end

function image = stripedImage()
image = uint8(repmat(mod(0:159,2)*255,120,1));
end

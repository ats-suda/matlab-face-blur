function window = faceBlurEditor(inputFile)
%FACEBLUREDITOR Open the local editor for adding and adjusting blur regions.
%   faceBlurEditor
%   faceBlurEditor("photo.jpg")

arguments
    inputFile (1,1) string = ""
end

original = [];
alpha = [];
sourceFile = "";
photo = gobjects(0);
detectorAvailable = ~isempty(which("vision.CascadeObjectDetector"));
detectionDone = false;
window = uifigure(Name="写真のぼかし",Position=[100 100 1050 735],Visible="off");

layout = uigridlayout(window,[4 1],RowHeight={37,37,"1x",35});
firstRow = uigridlayout(layout,[1 5],ColumnWidth={105,115,125,115,"1x"},Padding=0);
uibutton(firstRow,Text="画像を開く",ButtonPushedFcn=@openImage);
addButton = uibutton(firstRow,Text="範囲を追加",ButtonPushedFcn=@addEllipse,Enable="off");
detectButton = uibutton(firstRow,Text="顔の候補を検出",ButtonPushedFcn=@detectFaces,Enable="off");
removeButton = uibutton(firstRow,Text="選択範囲を削除",ButtonPushedFcn=@removeEllipses,Enable="off");
fileLabel = uilabel(firstRow,Text="JPEG または PNG を開いてください");

secondRow = uigridlayout(layout,[1 6],ColumnWidth={55,155,40,"1x",125,110},Padding=0);
uilabel(secondRow,Text="方式");
method = uidropdown(secondRow,Items=["レンズ風","ガウス"], ...
    ItemsData=["defocus","gaussian"],Value="defocus",ValueChangedFcn=@refreshPreview);
uilabel(secondRow,Text="強さ");
strength = uislider(secondRow,Limits=[0.15 0.80],Value=0.33, ...
    MajorTicks=[0.15 0.33 0.55 0.80],ValueChangedFcn=@refreshPreview);
preview = uicheckbox(secondRow,Text="結果をプレビュー",Tag="blurPreview", ...
    ValueChangedFcn=@refreshPreview,Enable="off");
saveButton = uibutton(secondRow,Text="別名で保存",ButtonPushedFcn=@saveImage,Enable="off");
view = uiaxes(layout,Tag="blurImageAxes");
axis(view,"off");
status = uilabel(layout,Text="画像を選ぶと編集を始められます。",WordWrap="on");

window.Visible = "on";
if inputFile ~= ""
    loadImage(inputFile);
end

    function openImage(~,~)
        [name, folder] = uigetfile({"*.jpg;*.jpeg;*.png","JPEG・PNG"}, "画像を開く");
        if isequal(name,0)
            return
        end
        loadImage(fullfile(folder,name));
    end

    function loadImage(path)
        try
            if contains(path,"://")
                error("FaceBlur:RemoteSource","URLではなく、PC上のJPEGまたはPNGを指定してください。");
            end
            [nextImage,nextAlpha] = readSource(path);
            absolutePath = canonicalImagePath(path);
        catch failure
            uialert(window,failure.message,"画像を開けません");
            return
        end

        delete(findall(view,"Type","images.roi.Ellipse"));
        original = nextImage;
        alpha = nextAlpha;
        sourceFile = absolutePath;
        [~,name,extension] = fileparts(sourceFile);
        fileLabel.Text = name + extension;
        fileLabel.Tooltip = sourceFile;
        cla(view);
        photo = imshow(original,Parent=view);
        if ~isempty(alpha)
            photo.AlphaData = im2double(alpha);
        end
        preview.Value = false;
        detectionDone = false;
        updateControls();
        status.Text = "範囲を追加してドラッグしてください。枠の中心とハンドルを動かして微調整できます。";
    end

    function addEllipse(~,~)
        editMode();
        box = drawellipse(view,Color=[0.05 0.75 0.85],FaceAlpha=0.06);
        if isempty(box) || ~isvalid(box)
            return
        end
        if isempty(box.Center) || any(box.SemiAxes <= 0)
            delete(box);
            return
        end
        box.Selected = true;
        status.Text = "追加しました。枠の移動・サイズ変更・回転ができます。";
    end

    function detectFaces(~,~)
        editMode();
        status.Text = "PC上で正面顔の候補を検出しています…";
        drawnow;
        try
            candidates = localFaceCandidates(original);
            for candidateIndex = 1:size(candidates,1)
                region = candidates(candidateIndex,:);
                existing = regionCoordinates();
                if isCovered(region(1:2),existing)
                    continue
                end
                drawellipse(view,Center=region(1:2),SemiAxes=region(3:4), ...
                    Color=[0.95 0.62 0.12],FaceAlpha=0.06);
            end
            detectionDone = true;
            updateControls();
            status.Text = "候補 " + size(candidates,1) + ...
                " 件。不要な枠を削除し、漏れた顔は手動で追加してください。";
        catch failure
            status.Text = "自動検出を利用できません。手動で範囲を追加できます。";
            uialert(window,failure.message,"顔候補を検出できません");
        end
    end

    function removeEllipses(~,~)
        editMode();
        boxes = findall(view,"Type","images.roi.Ellipse");
        selected = arrayfun(@(box)box.Selected,boxes);
        delete(boxes(selected));
        if any(selected)
            status.Text = "選択した枠を削除しました。";
        else
            status.Text = "削除する枠をクリックして選択してください。";
        end
    end

    function refreshPreview(~,~)
        if isempty(original)
            return
        end
        boxes = findall(view,"Type","images.roi.Ellipse");
        if ~preview.Value
            editMode();
            return
        end
        regions = regionCoordinates();
        if isempty(regions)
            editMode();
            status.Text = "プレビューする範囲を追加してください。";
            return
        end
        try
            photo.CData = applyFaceBlur(original,regions,strength.Value,method.Value);
            set(boxes,"Visible","off");
            updateControls();
            status.Text = "処理結果を表示中です。枠を編集するにはプレビューを解除してください。";
        catch failure
            editMode();
            uialert(window,failure.message,"プレビューできません");
        end
    end

    function editMode()
        preview.Value = false;
        photo.CData = original;
        set(findall(view,"Type","images.roi.Ellipse"),"Visible","on");
        updateControls();
    end

    function updateControls()
        isEditing = ~isempty(original) && ~preview.Value;
        addButton.Enable = isEditing;
        removeButton.Enable = isEditing;
        detectButton.Enable = isEditing && detectorAvailable && ~detectionDone;
        if ~detectorAvailable
            detectButton.Tooltip = "顔候補の検出には Computer Vision Toolbox が必要です。";
        end
        preview.Enable = ~isempty(original);
        saveButton.Enable = ~isempty(original);
    end

    function coordinates = regionCoordinates()
        boxes = findall(view,"Type","images.roi.Ellipse");
        coordinates = zeros(numel(boxes),5);
        for index = 1:numel(boxes)
            box = boxes(index);
            coordinates(index,:) = [box.Center box.SemiAxes box.RotationAngle];
        end
    end

    function saveImage(~,~)
        regions = regionCoordinates();
        if isempty(regions)
            status.Text = "保存する前に、ぼかす範囲を追加してください。";
            return
        end
        [folder,stem,extension] = fileparts(sourceFile);
        formats = {"*.jpg","JPEG"; "*.png","PNG"};
        if ~isempty(alpha)
            formats = {"*.png","PNG（透過を保持）"};
            extension = ".png";
        end
        [name,outFolder,filter] = uiputfile(formats,"処理結果を別名で保存", ...
            fullfile(folder,stem+"_ぼかし"+extension));
        if isequal(name,0)
            return
        end
        [~,~,chosenExtension] = fileparts(name);
        if isempty(chosenExtension)
            pattern = formats{filter,1};
            name = [name pattern(2:end)];
        end
        destination = fullfile(outFolder,name);
        try
            if isfile(destination) && sameFile(sourceFile,destination)
                error("FaceBlur:SamePath","元画像とは別のファイル名を指定してください。");
            end
            result = applyFaceBlur(original,regions,strength.Value,method.Value);
            writeResult(result,alpha,destination);
            status.Text = "保存しました  " + string(destination);
        catch failure
            uialert(window,failure.message,"保存できません");
        end
    end

end

function covered = isCovered(position,regions)
dx = position(1)-regions(:,1);
dy = position(2)-regions(:,2);
cosine = cosd(regions(:,5));
sine = sind(regions(:,5));
distance = hypot((cosine.*dx-sine.*dy)./regions(:,3), ...
    (sine.*dx+cosine.*dy)./regions(:,4));
covered = any(distance < 0.75);
end

function [photo,alpha] = readSource(path)
[~,~,extension] = fileparts(path);
switch lower(string(extension))
    case {".jpg",".jpeg"}
        [photo,map,alpha] = imread(path,AutoOrient=true);
    case ".png"
        [photo,map,alpha] = imread(path);
    otherwise
        error("FaceBlur:Format","JPEG または PNG を選んでください。");
end
if ~isempty(map)
    photo = im2uint8(ind2rgb(photo,map));
elseif islogical(photo)
    photo = im2uint8(photo);
end
end

function writeResult(photo,alpha,destination)
[~,~,extension] = fileparts(destination);
switch lower(string(extension))
    case ".png"
        if isempty(alpha)
            imwrite(photo,destination);
        else
            imwrite(photo,destination,Alpha=alpha);
        end
    case {".jpg",".jpeg"}
        if ~isempty(alpha)
            error("FaceBlur:Transparency","透過を保持するため、PNGで保存してください。");
        end
        imwrite(im2uint8(photo),destination,Quality=95);
    otherwise
        error("FaceBlur:Format","保存形式は JPEG または PNG を指定してください。");
end
end

function match = sameFile(left,right)
right = canonicalImagePath(right);
if ispc
    match = strcmpi(left,right);
else
    match = strcmp(left,right);
end
end

function path = canonicalImagePath(path)
if usejava("jvm")
    path = string(java.io.File(char(path)).getCanonicalPath());
else
    info = dir(path);
    assert(isscalar(info) && ~info.isdir,"画像ファイルのパスを取得できませんでした。");
    path = string(fullfile(info.folder,info.name));
end
end

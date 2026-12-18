# MATLAB Face Blur Editor

[日本語](README.md) · [Changelog](CHANGELOG.md)

Open a JPEG or PNG in MATLAB, mark the areas to blur, preview the result, and save a separate file. All image reading, face suggestions, blurring, and saving run locally in MATLAB.

Codex (ChatGPT) was used for implementation and documentation through the ChatGPT for Academic Researchers program.

## Requirements

- Tested on 64-bit Windows with MATLAB R2026a Update 2
- Image Processing Toolbox
- Computer Vision Toolbox for optional face suggestions

## Usage

Set your current MATLAB folder to this repository and run `faceBlurEditor`. You can also open an image directly.

```matlab
faceBlurEditor("C:/Photos/event.jpg")
```

The editor uses Japanese labels:

1. **画像を開く** (Open image) opens a JPEG or PNG.
2. **範囲を追加** (Add region) lets you drag an ellipse onto the image. Move, resize, or rotate it, or select it and use **選択範囲を削除** (Delete selected regions).
3. **顔の候補を検出** (Suggest faces) optionally adds editable regions from a pretrained frontal-face detector. Review profiles, masks, small faces, and reflections manually.
4. Choose **レンズ風** (lens-style defocus) or **ガウス** (Gaussian), then adjust the strength. Select **結果をプレビュー** (Preview result) to inspect the image. Clear the checkbox to resume editing.
5. Use **別名で保存** (Save as) to choose an output file. The default suffix is `_ぼかし`. Save transparent images as PNG to retain transparency.

The editor honors JPEG orientation metadata when loading. Exported images are re-encoded, so original metadata such as EXIF is omitted.

## Image data and privacy

The editor reads, previews, and blurs images in MATLAB on your computer. It does not send images to a server or a generative AI service, and it does not use input or output images to train or retrain a model.

Manual region selection and blurring use image processing. The optional face suggestion feature runs MATLAB's pretrained frontal-face detector locally and adds editable regions. [MathWorks face detector documentation](https://www.mathworks.com/help/vision/ref/vision.cascadeobjectdetector-system-object.html)

Previews are processed in memory. The editor writes an image file only when you choose **別名で保存** (Save as), at the destination you select.

## Try a group photo

The Artemis II crew demo applies lens-style defocus to four faces. Both comparison images are 960 × 1,200 pixels.

| Before | After |
| --- | --- |
| ![Artemis II crew before blurring](examples/artemis-ii-before.jpg) | ![Artemis II crew after blurring four faces](examples/artemis-ii-after.jpg) |

Photo credit: NASA / Josh Valcarcel. Wikimedia Commons identifies the original as public domain in the United States. This independent demonstration illustrates the editor without implying endorsement or approval by NASA or its crew. Consult NASA's guidelines for uses such as advertising or promotion that involve its insignia or a person's likeness. [Original image and rights information](https://commons.wikimedia.org/wiki/File:Artemis_2_Crew_Portrait.jpg) · [NASA Images and Media Usage Guidelines](https://www.nasa.gov/nasa-brand-center/images-and-media/)

```matlab
faceBlurEditor(fullfile("examples","artemis-ii-before.jpg"))
```

In the verified environment, face suggestions marked the four faces and one false positive in the lower left. Select the extra region, delete it, and adjust the remaining regions.

MathWorks also uses the group photo `visionteam.jpg` in its face detection example. [MathWorks face detection example](https://www.mathworks.com/help/vision/ref/vision.cascadeobjectdetector-system-object.html)

## Call the blur from MATLAB code

`applyFaceBlur` accepts an image array and one ellipse per row. Each row contains center X, center Y, horizontal radius, vertical radius, and rotation in degrees, using image pixel coordinates.

```matlab
image = imread("input.png");
regions = [320 240 40 55 0; 610 262 36 46 15];
result = applyFaceBlur(image,regions,0.33,"defocus");
imwrite(result,"output.png");
```

## Verification

On 64-bit Windows with MATLAB R2026a Update 2, we checked JPEG and PNG loading and export, 16-bit PNG transparency, region rotation and deletion, preview, and local face suggestions. Verification used the local MATLAB MCP Server. [MathWorks MATLAB MCP Server](https://www.mathworks.com/products/matlab-mcp-server.html)

| MCP tool | Check |
| --- | --- |
| `detect_matlab_toolboxes` | Confirmed Image Processing Toolbox and Computer Vision Toolbox |
| `check_matlab_code` | Static analysis reported zero issues |
| `evaluate_matlab_code` | Confirmed the MATLAB environment and image processing inputs and outputs |
| `run_matlab_file` | Ran face suggestion, false-positive removal, manual region adjustment, and preview on the Artemis II photo |
| `run_matlab_test_file` | All five unit tests passed with synthetic images |

```matlab
results = runtests("tests");
assertSuccess(results)
```

The GitHub Actions [Verify](.github/workflows/verify.yml) workflow is configured for public repositories. It installs MATLAB R2026a on Ubuntu and runs the unit tests. [MATLAB Actions licensing](https://github.com/matlab-actions/setup-matlab#licensing)

## License

The MIT license applies to the MATLAB code and the README text. The Artemis II images retain the usage conditions described in the group photo example. [LICENSE](LICENSE)

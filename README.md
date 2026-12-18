# 写真のぼかし（MATLAB）

[English (US)](README.en-US.md) · [変更履歴](CHANGELOG.md)

写真上でぼかす範囲を指定し、結果を確認して別ファイルに保存する MATLAB ツールです。画像の読み込み、顔候補の検出、ぼかし、保存はすべてローカルで実行します。

実装とドキュメントの作成には、ChatGPT for Academic Researchers program を通じて Codex（ChatGPT）を使用しました。

## 動作環境

- Windows（64ビット）の MATLAB R2026a Update 2 で動作確認
- Image Processing Toolbox
- Computer Vision Toolbox（顔候補の自動検出を使う場合）

## 使い方

このフォルダを MATLAB の現在のフォルダにして、コマンドウィンドウで次を実行します。

```matlab
faceBlurEditor
```

起動時に画像を指定することもできます。

```matlab
faceBlurEditor("C:/Photos/event.jpg")
```

1. 「画像を開く」で JPEG または PNG を選びます。
2. 「範囲を追加」を押し、写真上をドラッグして楕円を作ります。枠は移動、拡大・縮小、回転できます。不要な枠は選択して「選択範囲を削除」で取り除けます。
3. 任意で「顔の候補を検出」を押します。ローカルの学習済み正面顔検出器が編集可能な枠を追加します。横顔、マスク姿、小さな顔、鏡への写り込みは見逃すことがあるので、プレビュー前に確認してください。人物の役割は手動で判断します。
4. 「レンズ風」または「ガウス」を選び、強さを調整します。「結果をプレビュー」で確認し、枠を微調整するときはチェックを外します。
5. 「別名で保存」で出力先を指定します。初期ファイル名の末尾は `_ぼかし` です。透過画像は PNG で保存します。

JPEG は表示時に EXIF の向きを反映します。出力画像は再エンコードするため、元画像の EXIF 等のメタデータは引き継ぎません。

## 画像データの扱い

画像の読み込み、プレビュー、ぼかしは利用者のPC上の MATLAB で実行します。このツールは画像を外部サーバーや生成AIサービスに送信せず、入力画像や出力画像をAIの学習・再学習に使いません。

手動の範囲指定とぼかしは画像処理だけで動作します。任意の「顔の候補を検出」は、MATLAB に備わる学習済みの正面顔検出器をローカルで実行し、編集可能な枠を追加します。[MathWorks の顔検出器の説明](https://www.mathworks.com/help/vision/ref/vision.cascadeobjectdetector-system-object.html)

プレビューはメモリ上で処理します。画像ファイルの書き出しは「別名で保存」を実行したときだけで、指定した保存先に処理結果を作成します。

## 集合写真で試す

NASA の Artemis II 公式クルー写真で、4人の顔に「レンズ風」のぼかしを適用しました。比較用の画像はどちらも 960 × 1,200 ピクセルです。

| 処理前 | 処理後 |
| --- | --- |
| ![Artemis IIの集合写真（処理前）](examples/artemis-ii-before.jpg) | ![Artemis IIの集合写真（4人の顔をぼかした処理後）](examples/artemis-ii-after.jpg) |

撮影は NASA / Josh Valcarcel。Wikimedia Commons では、原画像は米国でパブリックドメインと表示されています。[原画像と利用条件](https://commons.wikimedia.org/wiki/File:Artemis_2_Crew_Portrait.jpg)

この比較は操作方法を説明するための独立した技術デモで、NASA や乗組員による推奨・承認を示唆しない形で掲載しています。画像内の NASA の標章や人物の肖像を広告・販促などに使う場合は、NASA のガイドラインに従ってください。[NASA の画像・メディア利用ガイドライン](https://www.nasa.gov/nasa-brand-center/images-and-media/)

処理前の画像をエディターで開くには、次を実行します。

```matlab
faceBlurEditor(fullfile("examples","artemis-ii-before.jpg"))
```

この環境で「顔の候補を検出」を実行すると、4人の顔と左下に1件の誤検出が表示されます。「選択範囲を削除」で不要な枠を外し、残りを調整できます。

MathWorks にも、集合写真 `visionteam.jpg` を使った顔検出の例題があります。[MathWorks 公式の顔検出例](https://jp.mathworks.com/help/vision/ref/vision.cascadeobjectdetector-system-object.html)

## MATLAB コードから使う

`applyFaceBlur` は画像配列と、1行につき1つの楕円を受け取ります。座標は画像ピクセル単位で、順に中心 X、中心 Y、横半径、縦半径、回転角（度）です。

```matlab
image = imread("input.png");
regions = [320 240 40 55 0; 610 262 36 46 15];
result = applyFaceBlur(image, regions, 0.33, "defocus");
imwrite(result, "output.png");
```

## 動作検証

Windows（64ビット）の MATLAB R2026a Update 2 で、JPEG・PNG の読み込みと保存、16ビット PNG の透過保持、楕円の回転・削除、プレビュー、顔候補の検出を確認しました。検証にはローカルの MATLAB MCP Server を使用しました。[MathWorks の MATLAB MCP Server](https://jp.mathworks.com/products/matlab-mcp-server.html)

| MCP ツール | 確認内容 |
| --- | --- |
| `detect_matlab_toolboxes` | Image Processing Toolbox と Computer Vision Toolbox のインストールを確認 |
| `check_matlab_code` | MATLAB コードを静的解析し、指摘 0 件 |
| `evaluate_matlab_code` | MATLAB の実行環境と画像処理の入出力を確認 |
| `run_matlab_file` | Artemis II の写真を使い、顔候補の検出、誤検出した枠の削除、枠の手動調整とプレビューを実行 |
| `run_matlab_test_file` | 合成画像を使った画像処理の単体テスト 5 件が合格 |

同じ単体テストを MATLAB のコマンドウィンドウから実行できます。

```matlab
results = runtests("tests");
assertSuccess(results)
```

GitHub Actions の [Verify](.github/workflows/verify.yml) は、公開リポジトリで Ubuntu 上の MATLAB R2026a をセットアップし、この単体テストを実行する設定です。[MATLAB Actions のライセンス条件](https://github.com/matlab-actions/setup-matlab#licensing)

## ライセンス

このプロジェクトの MATLAB コードと README の本文には MIT ライセンスを適用します。[LICENSE](LICENSE)

Artemis II の処理前・処理後の画像については、「集合写真で試す」に記載した原画像の利用条件と NASA のガイドラインを参照してください。

# ASTRA · 4K CPU study

**Nine times the pixels. The same 998 bytes.**

This version runs the equations of the [720p original](../README.md) on a 3840 × 2160 grid. The two programs have different compressed payloads. Each contains a 41-byte launcher and 957 bytes of compressed code, including the same stereo music expression.

At 09:24 in the technical demo, the camera moves into the lightning reflected in the sphere. Both stills show frame 3900, exactly 02:36 into the five-minute sequence. Compare the [720p source](../Source/source.zsh) and [4K source](Source/source.zsh) to see how the ray directions are calculated.

**Contains lightning flashes.** The program outputs frames on a 25 fps timeline. Rendering on the CPU can be much slower. On an Apple M5 Max, 30 frames of daylight averaged 8.6 fps and 30 night frames averaged 4.1 fps. The film uses a separate [Metal renderer](../4K60/README.md) to export 4K at 60 fps.

## Verify the program ／ 容量とソースを確認する

Run these commands inside this directory. Python 3 and the Brotli CLI are required for the second command.

```sh
wc -c ASTRA.command
python3 Source/build.py
```

For playback, see the [Mac requirements](../README.md#run-on-macos). From this folder, run `zsh ./ASTRA.command`. Press Q to exit.

## 日本語

**画素数は9倍。容量は、同じ998バイト。**

比較用の 4K 試作版は、原作と同じシーンを 3840 × 2160 の各画素で計算します。起動部は 41 バイト、圧縮したコードは 957 バイト。ステレオ音楽の式も原作と共通です。

技術解説の 9 分 24 秒から映る 2 枚は、どちらも本編の 2 分 36 秒にあたるフレーム番号 3900 を描いたものです。Apple M5 Max で昼と夜を各 30 枚計測したところ、CPU 描画は昼が毎秒 8.6 枚、夜が毎秒 4.1 枚でした。25fps の実時間再生には追いつかないため、鑑賞には [Metal 版](../4K60/README.md) の書き出しをおすすめします。

雷の点滅があります。[Mac の動作環境](../README.md#日本語) を確認し、このフォルダで `zsh ./ASTRA.command` を実行します。終了は Q キーです。

# ASTRA

**A Five-Minute Universe in 998 Bytes**　·　998byteに閉じ込めた5分間の宇宙

![ASTRA. Lightning and the aurora reflected in a sphere above the ocean.](art/ASTRA.jpg)

[Macintosh demo](ASTRA.command)　·　[Unpacked source](Source/source.zsh)　·　[4K CPU study](4K25/README.md)　·　[4K60 renderer](4K60/render.metal)　·　[日本語](#日本語)

A mirror floats over the sea. Night falls, lightning branches over the water, and the music follows the sphere from left to right.

**998 bytes** is the size of the Macintosh program, including its launcher. It generates the picture and stereo music at playback time. It uses system libraries and external tools. No image files, meshes or audio recordings are loaded by the demo.

| | Macintosh program | Five-minute film |
| --- | --- | --- |
| Picture | 1280 × 720 at 25 fps | 3840 × 2160 at 60 fps |
| Rendering | C, SIMD and Grand Central Dispatch | Metal, 16 samples per pixel |
| Audio | Synthesized stereo at 44.1 kHz | The same score at 48 kHz |
| Entry point | [ASTRA.command](ASTRA.command) | [4K60/export.zsh](4K60/export.zsh) |

The separate 4K renderer computes each frame from the scene equations. The film, titles and technical walkthrough are outside the 998-byte program.

**Nine times the pixels. The same 998 bytes.** The [4K CPU study](4K25/README.md) draws the same instant on a 3840 × 2160 grid. It is a separate 998-byte program. The comparison in the technical demo starts at 09:24.

## Run on macOS

**Contains lightning flashes.** Headphones make the stereo movement easier to hear.

The launcher uses zsh, Apple Command Line Tools with the macOS SDK, the Brotli CLI and FFplay with the lavfi input and apulsator filter. Playback speed depends on the CPU. Read the [source](Source/source.zsh) before running it. The launcher compiles a local renderer and pipes the frames to FFplay.

From the project directory, run the following command. Press Q to exit.

```sh
zsh ./ASTRA.command
```

## Where the bytes go

| Part | Bytes |
| --- | ---: |
| zsh launcher | 41 |
| Brotli payload | 957 |
| **ASTRA.command** | **998** |

The unpacked [source](Source/source.zsh) is 1,846 bytes. With Python 3 and the Brotli CLI you can reconstruct the program using the [packing plan](Source/plan.txt) and compare every byte. These commands do not launch the demo.

```sh
wc -c ASTRA.command 4K25/ASTRA.command
python3 Source/build.py
python3 4K25/Source/build.py
shasum -a 256 -c SHA256SUMS
```

## One function, two landscapes

This is the recursive function from the original program, with spacing added for reading.

```c
float C(float t, float s, int i) {
    return i ? sin(t + sin(s))
             + C(1.2*s + 1.6*t + sin(s), 1.6*s - 1.2*t, i-1) * .5
             : 0;
}
```

Each layer turns and distorts the coordinates and contributes half as much as the previous one. Five layers shape the wave slopes. Seven give the clouds their finer detail. The [Metal version](4K60/render.metal) calls the same pattern `sea`.

The score has a pulse every half second. Echoes return at 375 and 750 milliseconds. The left and right channels follow the camera’s roughly one-minute sway. See [the audio extraction script](4K60/soundtrack.py).

## Render the film

Use a Mac with Metal and hardware HEVC Main 10 encoding, Apple Command Line Tools, Brotli, Python 3.11 or later, FFmpeg and FFprobe. Allow about 16 GB for the film and intermediate files. [Render notes](4K60/README.md)

```sh
zsh 4K60/export.zsh
```

## 日本語

鏡の球体に映る海。空を渡る稲妻。球体に寄り添って左右を移動する音楽。ASTRA は、これらを再生時に数式から生み出す Macintosh 用の作品です。雷の点滅があります。

**998 バイト**は、起動部 41 バイトと圧縮したコード 957 バイトを合わせた [Mac 版本体](ASTRA.command) の容量です。システムのライブラリや外部ツールは含みません。再生時に画像、立体モデル、録音音源を読み込むことはありません。

- **再生**　macOS、Apple Command Line Tools と SDK、Brotli、lavfi と apulsator に対応する FFplay が必要です。[展開後のコード](Source/source.zsh) を確認し、このフォルダで `zsh ./ASTRA.command` を実行します。Q キーで終了します。
- **仕組み**　上の関数 C は、波の向きと強さを変えながら、海面には 5 層、雲には 7 層の揺らぎを重ねます。音楽は半秒ごとの拍に 375 ミリ秒と 750 ミリ秒の反響を加えています。
- **再構築**　Python 3 と Brotli があれば `python3 Source/build.py` で本体を再構築し、元のファイルと照合できます。
- **4K 試作版**　[998 バイトの 4K 試作版](4K25/README.md) も収録しています。技術解説の 9 分 24 秒から、原作と同じ瞬間の波を両者で比較できます。
- **4K 映像**　Mac 版は 720p・25fps です。5 分間の本編は [Metal 版](4K60/README.md) で同じシーンを 4K・60fps で描画しています。

制作：偏った生成AI実験室

Created with OpenAI Codex · GPT-6.3 Astra

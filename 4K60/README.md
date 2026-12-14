# ASTRA　4K60

The original [Macintosh program](../ASTRA.command) generates 720p at 25 fps. The [Metal renderer](render.metal) draws the same scene directly at 3840 × 2160 and 60 fps. This source package covers the five-minute film. Contains lightning flashes.

## Reading the scene

- `sea` layers sine waves. At every step the coordinates turn and the amplitude halves. The same function shapes the water and the clouds.
- `trace` follows rays from the camera. When a ray meets the sphere or the water, the surface normal determines the next direction. A ray can bounce up to three times.
- `render` averages 16 samples per pixel. The offsets distribute them over space and a shutter interval of 1/120 second, softening moving edges.
- [soundtrack.py](soundtrack.py) extracts the audio expression from the Mac program. Echoes at 375 and 750 ms add rhythm, and the stereo balance follows the camera’s lateral cycle.

## 光と音の読み方

- `sea` は向きと大きさを変えながら正弦波を重ね、海面や雲の細部を描いている。
- `trace` は視点から光線をたどり、球面や水面の傾きに応じて反射の向きを変えている。光線の先にある空が、ひとつの画素の色を決める。
- `render` は位置と時刻を少しずつずらして光を拾い、16 回分の平均を取って輪郭を滑らかにしている。
- [soundtrack.py](soundtrack.py) は Mac 版から音の式を取り出す。半秒の拍に二つの反響を重ね、カメラの動きに合わせて左右の音量を変えている。

## Export ／ 書き出し

Run `zsh export.zsh` from this directory. A new folder will contain the five-minute film and the intermediate files. See [requirements](../README.md).

このフォルダで `zsh export.zsh` を実行すると、新規フォルダに 5 分間の映像と中間ファイルを生成します。[必要な環境](../README.md) をご覧ください。

from pathlib import Path
import hashlib, subprocess as sp,sys
src=Path(sys.argv[1])
b=src.read_bytes()
assert len(b)==998 and hashlib.sha256(b).hexdigest()=='07584c68a9f0fc9b16d39779e11d0e46ca8f38fa33b840fb156e1a26c2881b92'
s=sp.check_output(['brotli','-d'],input=b.split(b'\n',2)[2]).decode()
graph='aevalsrc='+s.split('aevalsrc=')[1].split('[out1]')[0]
assert ',apulsator=' in graph
print(graph,flush=True)
ff=['ffmpeg','-nostdin','-v','error','-xerror','-n']
sp.run(ff+['-f','lavfi','-i',graph,'-f','f64le','original.pcm'],check=True)
with open('original.pcm','rb') as f: digest=hashlib.file_digest(f,'sha256').hexdigest()
print(digest,flush=True)
if digest != 'fda729473a8f656b1d8b5d651372f71413c13dec0b51eaa0ca11b1daffb45ce9':
 print('PCM differs from the reference. Check the FFmpeg version and audio output.', file=sys.stderr)
sp.run(ff+['-f','f64le','-ar','44100','-ac','2','-i','original.pcm','-af','aresample=48000:filter_size=64,apad=whole_len=14400000,atrim=end_sample=14400000','-c:a','aac','-b:a','320k','-ar','48000','-ac','2','audio.m4a'],check=True)

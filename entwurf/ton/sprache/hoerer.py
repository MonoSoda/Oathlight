"""Gegenhoerer: liest 'sprache<TAB>datei' von der Eingabe, antwortet mit dem verstandenen Text. HOER=<Ordner Whisper>"""
import sys, os, glob, sherpa_onnx, soundfile as sf
from math import gcd
from scipy.signal import resample_poly
d = os.environ['HOER'].rstrip('/') + '/'; g = lambda p: [f for f in glob.glob(d + p) if 'int8' in f][0]
R = {}
for z in sys.stdin:
    l, f = z.rstrip('\n').split('\t')
    if l not in R: R[l] = sherpa_onnx.OfflineRecognizer.from_whisper(encoder=g('*encoder*'), decoder=g('*decoder*'), tokens=glob.glob(d + '*tokens.txt')[0], language=l, num_threads=1)
    x, q = sf.read(f); k = gcd(q, 16000); x = resample_poly(x, 16000 // k, q // k).astype('float32')[:16000 * 29]
    s = R[l].create_stream(); s.accept_waveform(16000, x); R[l].decode_stream(s); print('=' + s.result.text.strip().replace('\n', ' '), flush=True)

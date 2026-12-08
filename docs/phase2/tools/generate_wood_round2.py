import numpy as np
from PIL import Image
rng = np.random.default_rng(20261209)
def hex2rgb(h):
    h=h.lstrip("#"); return np.array([int(h[i:i+2],16) for i in (0,2,4)],dtype=np.float64)
def smooth_noise(n, scale=1.0):
    # random walk smoothed -> irregular 1D profile
    x = rng.normal(0,1,n)
    k = max(3,int(n*0.06))
    ker = np.ones(k)/k
    y = np.convolve(x, ker, mode='same')
    y = (y-y.mean())/(y.std()+1e-9)
    return y*scale
def wood(w,h,horizontal=True):
    yy,xx=np.mgrid[0:h,0:w].astype(np.float64)
    if horizontal: across,along, L,S = yy,xx,w,h
    else: across,along, L,S = xx,yy,h,w
    # gentle warp: 2px max
    warp = 1.6*np.sin(along/170.0+0.4)+0.8*np.sin(along/67.0)
    pos = across + warp
    # irregular grain profile across short axis: smooth noise, ~14 broad bands
    prof = smooth_noise(S, 1.0)
    # interpolate profile at pos
    idx = np.clip(pos,0,S-1)
    base_prof = np.interp(idx, np.arange(S), prof)
    # fine detail
    fine = 0.35*np.sin(pos*2.1 + 0.5*np.sin(along/90.0))
    t = np.clip(0.5 + 0.42*base_prof + 0.18*fine, 0, 1)
    c_light=hex2rgb("#6A4A2B"); c_mid=hex2rgb("#4A3520"); c_dark=hex2rgb("#2C1F12")
    out=np.zeros((h,w,3))
    for ch in range(3):
        out[...,ch]=np.where(t>0.5, c_mid[ch]+(c_light[ch]-c_mid[ch])*(t-0.5)*2.0, c_mid[ch]+(c_dark[ch]-c_mid[ch])*(0.5-t)*2.0)
    # sparse dark grain lines: a few thin lines following warp
    for _ in range(14):
        off = rng.uniform(0,S)
        amp = rng.uniform(0.5,1.5)
        line = np.abs(pos-off) < amp
        out[line] *= 0.72
    # sparse light streaks
    for _ in range(10):
        off = rng.uniform(0,S)
        line = np.abs(pos-off) < 1.0
        out[line] *= 1.18
    grad = np.linspace(0.94,1.06,L)
    if horizontal: out*=grad[None,:,None]
    else: out*=grad[:,None,None]
    return np.clip(out,0,255).astype(np.uint8)
Image.fromarray(wood(1024,128,True)).save("/tmp/tex/wood_h.png")
Image.fromarray(wood(128,1024,False)).save("/tmp/tex/wood_v.png")
print("wood2 done")

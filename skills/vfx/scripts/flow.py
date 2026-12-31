# How a film flows at full speed: change of the picture from one real frame to the next. python flow.py film start end
import sys,subprocess,numpy as np
f,a,b=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]); W,H=160,90
raw=subprocess.run(["ffmpeg","-v","error","-ss",str(a),"-t",str(b-a),"-i",f,"-vf",f"fps=60,scale={W}:{H}","-f","rawvideo","-pix_fmt","rgb24","-"],capture_output=True).stdout
v=np.frombuffer(raw,np.uint8).reshape(-1,H,W,3).astype(float); d=np.abs(np.diff(v,axis=0)).mean((1,2,3)); lum=v.mean((1,2,3))
same=d<.05; print("frames",len(v),"| repeated by the recorder %.0f%%"%(100*same.mean()))
t=a+np.arange(1,len(v))/60; k=~same; T,D=t[k],d[k]; med=np.array([np.median(D[max(0,i-9):i+10]) for i in range(len(D))])
print("pops (change > 4x its neighbours and > 14):"," ".join("%.2f:%.0f"%(x,y) for x,y,m in zip(T,D,med) if y>14 and y>4*m) or "none")
s=np.convolve(d,np.ones(15)/15,"same"); low=s<.8; out=[];i=0
while i<len(low):
    if low[i]:
        j=i
        while j<len(low) and low[j]: j+=1
        if j-i>12: out.append("%.2f-%.2f"%(t[i],t[j-1]))
        i=j
    else: i+=1
print("still for over 0.2 s:"," ".join(out) or "none"); L=np.abs(np.diff(lum)); print("flashes (whole picture jumps > 25 of 255):"," ".join("%.2f"%x for x,y in zip(t,L) if y>25) or "none")

import json, math, numpy as np, hashlib
from PIL import Image
R=json.load(open('rig.json')); S=512; GROUND=S-17; FILL=0.835
SCALE=[1.0]
def M_t(x,y): return np.array([[1,0,x],[0,1,y],[0,0,1.]])
def M_r(d): a=math.radians(d); c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1.]])
def M_s(sx,sy): return np.diag([sx,sy,1.])
def render(P,TEX,pose,show=()):
  cache={}
  def world(n):
    if n in cache: return cache[n]
    p=P[n]; po=pose.get(n,{}); sx,sy=po.get('scale',(1,1)); dx,dy=po.get('off',(0,0))
    loc=M_t(p['rest']['pos'][0]+dx,p['rest']['pos'][1]+dy)@M_r(p['rest']['rot']+po.get('rot',0))@M_s(sx*p['rest']['scale'][0],sy*p['rest']['scale'][1])@M_t(-p['pivot'][0],-p['pivot'][1])
    par=world(p['parent']) if p['parent'] else M_t(S/2,GROUND-60)@M_s(SCALE[0],SCALE[0])
    cache[n]=par@loc; return cache[n]
  cv=Image.new('RGBA',(S,S)); joints={}
  for n in sorted(P,key=lambda k:P[k]['z']):
    p=P[n]
    if p.get('swap') and n not in show: continue
    M=world(n); cv.alpha_composite(TEX[n].transform((S,S),Image.AFFINE,tuple(np.linalg.inv(M)[:2].ravel()),Image.BICUBIC))
    if p['parent'] and not p.get('swap'): joints[n]=(M@[*p['pivot'],1])[:2]
  a=np.asarray(cv)[...,3]; sh=GROUND-np.nonzero((a>128).any(1))[0].max()
  c2=Image.new('RGBA',(S,S)); c2.alpha_composite(cv,(0,sh) if sh>=0 else (0,0),(0,0) if sh>=0 else (0,-sh))
  return c2,{k:(x,y+sh) for k,(x,y) in joints.items()}
def walk(i,n=8):
  t=2*math.pi*i/n; s=math.sin(t)
  return {'leg_near':{'rot':-30*s},'leg_far':{'rot':30*s},'arm_near':{'rot':20*s},'arm_far':{'rot':-20*s},
          'body':{'off':(0,-8*abs(math.cos(t))),'rot':3},'sprout':{'rot':10*math.sin(2*t-1.2)}}
def idle(i,n=6):
  t=2*math.pi*i/n; q=math.sin(t); inv=(1/(1+0.02*q),1/(1-0.025*q))
  return {'body':{'scale':(1+0.02*q,1-0.025*q)},'arm_l':{'rot':3*q},'arm_r':{'rot':-3*q},'sprout':{'rot':7*math.sin(t-1.0)},'leg_l':{'scale':inv},'leg_r':{'scale':inv}}
def seam(cv,j,r=7):
  a=np.asarray(cv)[...,3]; yy,xx=np.mgrid[:S,:S]; return {k:float((a[(xx-x)**2+(yy-y)**2<=r*r]>=250).mean()) for k,(x,y) in j.items()}
if __name__=='__main__':
  for name,setn,fn,n,fps in [('walk','walk',walk,8,8),('idle','idle',idle,6,6)]:
    P=R['sets'][setn]['parts']; TEX={k:Image.open(v['file']).convert('RGBA') for k,v in P.items()}
    SCALE[0]=0.5; c0,_=render(P,TEX,{}); a0=np.asarray(c0)[...,3]>128; ys=np.nonzero(a0.any(1))[0]; SCALE[0]=0.5*FILL*S/(ys.max()-ys.min()+1)
    print(name,'body texture sha256',hashlib.sha256(TEX['body'].tobytes()).hexdigest()[:16],'(single texture used for all frames)')
    frames=[];worst={}
    for i in range(n):
      show=[k for k in P if P[k].get('swap')=='blink'] if (name=='idle' and i==3) else []
      cv,j=render(P,TEX,fn(i,n),show); frames.append(cv); cv.save(f'preview/{name}_{i+1}.png')
      for k,v in seam(cv,j).items(): worst[k]=min(worst.get(k,1),v)
    sh=Image.new('RGBA',(S*n,S)); [sh.paste(f,(i*S,0)) for i,f in enumerate(frames)]; sh.save(f'preview/hero_{name}_sheet_512.png')
    sh.resize((256*n,256),Image.LANCZOS).save(f'preview/hero_{name}_sheet_256.png')
    g=[]
    for f in frames: b=Image.new('RGBA',(S,S),(70,58,45,255)); b.alpha_composite(f); g.append(b.convert('RGB').quantize(255))
    g[0].save(f'preview/hero_{name}.gif',save_all=True,append_images=g[1:],duration=int(1000/fps),loop=0)
    fills=[];pads=[]
    for f in frames:
      a=np.asarray(f)[...,3]>128; ys=np.nonzero(a.any(1))[0]; xs=np.nonzero(a.any(0))[0]; fills.append((ys.max()-ys.min()+1)/S); pads.append(min(S-1-ys.max(),ys.min(),xs.min(),S-1-xs.max()))
    print(name,'scale %.3f fill %.1f-%.1f%% min pad %dpx'%(SCALE[0],100*min(fills),100*max(fills),min(pads)))
    print(name,'joint opaque min:',{k:round(v,3) for k,v in worst.items()})

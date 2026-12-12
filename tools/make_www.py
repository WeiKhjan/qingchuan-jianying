# Builds www/index.html for the app from the web version: local three.js and font, plus Android back-button handling.
import sys
src, dst = sys.argv[1], sys.argv[2]
s = open(src, encoding='utf-8').read()
def rep(a, b):
    global s
    assert s.count(a) == 1, a[:60]
    s = s.replace(a, b)
rep('<link rel="preconnect" href="https://fonts.googleapis.com">\n<link href="https://fonts.googleapis.com/css2?family=Ma+Shan+Zheng&display=swap" rel="stylesheet">', '<link rel="stylesheet" href="fonts.css">')
rep('<script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"></script>', '<script src="three.min.js"></script>')
rep("3D 引擎载入失败，请检查网络后刷新。", "3D 引擎载入失败，请重新打开游戏。")
rep("/* ---------------- boot ---------------- */", """/* ---------------- native app hooks ---------------- */
const CAP=window.Capacitor;
if(CAP&&CAP.isNativePlatform&&CAP.isNativePlatform()){
  const Pl=CAP.Plugins||{};
  try{Pl.StatusBar&&Pl.StatusBar.hide();}catch(e){}
  try{Pl.App&&Pl.App.addListener('backButton',()=>{if(DL) return; if(state==='menu') closeMenu(); else if(state==='play') openMenu(); else if(state==='title'&&Pl.App.exitApp) Pl.App.exitApp();});}catch(e){}
  try{Pl.App&&Pl.App.addListener('pause',()=>{save(); if(AU.c) AU.c.suspend();});}catch(e){}
  try{Pl.App&&Pl.App.addListener('resume',()=>{if(AU.c&&state!=='title') AU.c.resume();});}catch(e){}
}
/* ---------------- boot ---------------- */""")
open(dst, 'w', encoding='utf-8').write(s)
import os, shutil
glb = os.path.join(os.path.dirname(os.path.abspath(src)), 'mann.glb')
if os.path.exists(glb): shutil.copy(glb, os.path.join(os.path.dirname(os.path.abspath(dst)), 'mann.glb'))
print('wrote', dst)

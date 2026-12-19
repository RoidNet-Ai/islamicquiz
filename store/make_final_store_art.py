#!/usr/bin/env python3
"""Compose final islamicquiz store art from final-UI emulator captures (1.0.0+4).
Input dir: raw captures. Output: repo-relative tree under OUT.
Latin digits only; no phone text; no test ads (crops stop above banner/nav)."""
import os, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter

SRC=os.environ.get('SRC','build/final-shots'); OUT=os.environ.get('OUT','.')
GREEN=(7,52,38); GREEN2=(13,84,60); GOLD=(232,197,130); CREAM=(250,247,238); WHITE=(255,255,255)
F_EN="/usr/share/fonts/truetype/noto/NotoSans-ExtraBold.ttf"
F_EN2="/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf"
F_AR="/usr/share/fonts/truetype/noto/NotoKufiArabic-ExtraBold.ttf"
F_AR2="/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf"

_BGC={}
def bg(w,h):
    if (w,h) in _BGC: return _BGC[(w,h)].copy()
    grad=Image.new('RGB',(1,256))
    for y in range(256):
        u=y/255; grad.putpixel((0,y),tuple(int(GREEN[i]+(GREEN2[i]-GREEN[i])*(1-u)*0.7) for i in range(3)))
    img=grad.resize((w,h)); d=ImageDraw.Draw(img,'RGBA')
    # subtle eight-point stars
    step=max(240,min(w,h)//4); r=step*0.32
    for gy in range(-1,h//step+2):
        for gx in range(-1,w//step+2):
            cx=gx*step+(step//2 if gy%2 else 0); cy=gy*step
            pts=[]
            for k in range(16):
                ang=math.pi*k/8; rad=r if k%2==0 else r*0.45
                pts.append((cx+rad*math.cos(ang),cy+rad*math.sin(ang)))
            d.polygon(pts,outline=(232,197,130,15),width=3)
    _BGC[(w,h)]=img.copy()
    return img

def font(ar,size,bold=True):
    return ImageFont.truetype(F_AR if ar else F_EN, size)

def fit(d,text,ar,max_w,start):
    s=start
    while s>24:
        f=font(ar,s)
        if d.textlength(text,font=f)<=max_w: return f
        s-=6
    return font(ar,24)

def shot(name, crop_bottom=2060):
    im=Image.open(os.path.join(SRC,name)).convert('RGB')
    return im.crop((0,96,im.width,min(crop_bottom,im.height)))

def paste_phone(canvas, im, cx, top, pw, radius=64, border=10):
    ph=int(im.height*pw/im.width)
    ph=min(ph, canvas.height-top+int(canvas.height*0.02))
    pw2=int(im.width*ph/im.height)
    s=im.resize((pw2,ph),Image.LANCZOS)
    x=int(cx-pw2/2); y=top
    shadow=Image.new('RGBA',canvas.size,(0,0,0,0))
    ImageDraw.Draw(shadow).rounded_rectangle([x-14,y-6,x+pw2+14,y+ph+30],radius+14,fill=(0,0,0,140))
    canvas.paste(Image.alpha_composite(canvas.convert('RGBA'),shadow.filter(ImageFilter.GaussianBlur(24))).convert('RGB'),(0,0))
    d=ImageDraw.Draw(canvas)
    d.rounded_rectangle([x-border,y-border,x+pw2+border,y+ph+border],radius+border,fill=GOLD)
    mask=Image.new('L',(pw2,ph),0); ImageDraw.Draw(mask).rounded_rectangle([0,0,pw2,ph+radius*2],radius,fill=255)
    canvas.paste(s,(x,y),mask)
    return pw2,ph

def card(size, ar, headline, sub, im):
    w,h=size; c=bg(w,h); d=ImageDraw.Draw(c)
    scale=(h/2450) if w/h>0.6 else w/1320
    # pill
    pill="أسئلة دينية" if ar else "ISLAMIC QUIZ"
    pf=fit(d,pill,ar,w*0.5,int(54*scale)); tw=d.textlength(pill,font=pf)
    px=(w-tw)/2-int(42*scale); py=int(56*scale)
    d.rounded_rectangle([px,py,px+tw+int(84*scale),py+int(96*scale)],int(48*scale),fill=GOLD)
    d.text((w/2,py+int(48*scale)),pill,font=pf,fill=GREEN,anchor="mm")
    lines=headline.split("\n"); y=int(190*scale)
    for i,line in enumerate(lines):
        f=fit(d,line,ar,w*0.92,int(148*scale))
        d.text((w/2,y),line,font=f,fill=WHITE if i==0 else GOLD,anchor="ma")
        y+=int(f.size*(1.5 if ar else 1.22))
    sf=fit(d,sub,ar,w*0.92,int(62*scale))
    d.text((w/2,y+int(10*scale)),sub,font=sf,fill=CREAM,anchor="ma")
    top=y+int(150*scale)
    paste_phone(c,im,w/2,top,int(w*(0.58 if w/h>0.6 else 0.86)),radius=int(64*scale),border=max(6,int(10*scale)))
    return c

# locale -> list of (file, crop_bottom, en_head, en_sub, ar_head, ar_sub)
AR=[
 ("03-home.png",2060,"تعلّم وتذكّر","جولة من 10 أسئلة، سؤال بعد سؤال"),
 ("04-categories.png",2060,"6 فئات","الأنبياء، القرآن، السيرة وأكثر"),
 ("05-free-question.png",2060,"أسئلة واضحة","نص كبير وخيارات سهلة"),
 ("06-free-answer.png",2140,"شرح لكل إجابة","اعرف الجواب ومصدره"),
 ("03-home.png",2060,"تحدي اليوم","10 أسئلة جديدة كل يوم"),
 ("04-categories.png",2060,"العب مع صديق","وضع التحدي الثنائي"),
 ("08-settings.png",2060,"عربي وإنجليزي","بدّل اللغة في أي وقت"),
 ("06-free-answer.png",2140,"مصادر موثقة","إجابات بشرح ومصدر"),
 ("05-free-question.png",2060,"يعمل دون اتصال","تعلّم في أي مكان"),
 ("03-home.png",2060,"اختر موضوعًا وابدأ","١١٣٦ سؤالًا في ست فئات"),
]
EN=[
 ("10-home-en.png",2060,"Learn and\nremember","A round of 10 questions"),
 ("11-categories-en.png",1660,"6 categories","Prophets, Quran, Sira and more"),
 ("12-question-en.png",2060,"Clear questions","Big text, easy choices"),
 ("12-question-en.png",2060,"Every answer\nexplained","See the answer and its source"),
 ("10-home-en.png",2060,"Daily\nchallenge","10 new questions every day"),
 ("11-categories-en.png",1660,"Play with\na friend","Duel mode for two players"),
 ("13-settings-en.png",2060,"Arabic + English","Switch language any time"),
 ("12-question-en.png",2060,"Checked\nsources","Answers with explanation"),
 ("10-home-en.png",2060,"Works\noffline","Learn anywhere"),
 ("11-categories-en.png",1660,"Pick a topic, start now","1136 questions across six categories"),
]

def save(img,rel):
    p=os.path.join(OUT,rel); os.makedirs(os.path.dirname(p),exist_ok=True)
    img.quantize(colors=256,method=Image.MEDIANCUT).save(p,"PNG",optimize=True); print(rel,img.size,os.path.getsize(p))

for ar,rows,loc,play in ([] if os.environ.get('ONLY_WIDE') else [(True,AR,"ar-SA","ar"),(False,EN,"en-US","en-US")]):
    for i,(name,cb,head,sub) in enumerate(rows,1):
        im=shot(name,cb)
        save(card((1320,2868),ar,head,sub,im),f"fastlane/screenshots/{loc}/designed/{i:02d}.png")
        save(card((1179,2556),ar,head,sub,im),f"fastlane/screenshots/{loc}/designed-1179x2556/{i:02d}.png")
        ip=card((2048,2732),ar,head,sub,im)
        save(ip,f"fastlane/screenshots/{loc}/designed-ipad-2048x2732/{i:02d}.png")
        save(ip,f"fastlane/screenshots/{loc}/ipad13/{i:02d}.png")
        if i<=8:
            save(card((1080,1920),ar,head,sub,im),f"fastlane/metadata/android/{play}/images/phoneScreenshots/designed/{i:02d}.png")

def wide(size,ar,title,sub,shots_list):
    w,h=size;c=bg(w,h);scale=h/1646;rtl=ar
    n=len(shots_list)
    # phone width from height so phones fill vertically, never overlap text zone
    pw=int(h*0.86*1080/1964)
    max_total=int(w*0.47)
    if n*pw+(n-1)*int(50*scale)>max_total:
        pw=(max_total-(n-1)*int(50*scale))//n
    total=n*pw+(n-1)*int(50*scale)
    startx=int(w*0.045) if rtl else w-int(w*0.045)-total
    for i,im in enumerate(shots_list):
        paste_phone(c,im,startx+i*(pw+int(50*scale))+pw/2,int(h*(0.07 if h<2000 else 0.17)),pw,radius=int(56*scale),border=max(6,int(10*scale)))
    d=ImageDraw.Draw(c)
    tx=w*0.76 if rtl else w*0.24
    lines=title.split("\n"); y=int(h*(0.26 if h<2000 else 0.34))
    for i,line in enumerate(lines):
        f=fit(d,line,ar,w*0.38,int(min(250*scale,300)))
        d.text((tx,y),line,font=f,fill=WHITE if i==0 else GOLD,anchor="ma"); y+=int(f.size*(1.85 if ar else 1.38))
    sf=fit(d,sub,ar,w*0.38,int(min(88*scale,110)))
    d.text((tx,y+int(16*scale)),sub,font=sf,fill=CREAM,anchor="ma")
    d.rounded_rectangle([tx-int(110*scale),y+int(200*scale),tx+int(110*scale),y+int(216*scale)],8,fill=GOLD)
    return c

for ar,loc,play in [(True,"ar-SA","ar"),(False,"en-US","en-US")]:
    home=shot("03-home.png" if ar else "10-home-en.png")
    ques=shot("05-free-question.png" if ar else "12-question-en.png")
    cats=shot("04-categories.png" if ar else "11-categories-en.png",2060 if ar else 1660)
    title="أسئلة دينية" if ar else "Islamic Quiz"
    sub="تعلّم وتذكّر، سؤال بعد سؤال" if ar else "Learn and remember, one question at a time"
    save(wide((3840,1646),ar,title,sub,[home,ques]),f"fastlane/screenshots/{loc}/designed/header-3840x1646.png")
    save(wide((3840,2560),ar,title,sub,[home,ques,cats]),f"fastlane/screenshots/{loc}/designed/search-3840x2560.png")
    # feature graphic 1024x500
    save(wide((1024,500),ar,title,("أكثر من 1100 سؤال" if ar else "1100+ questions"),[home]),f"fastlane/metadata/android/{play}/images/featureGraphic.png")
print("done")

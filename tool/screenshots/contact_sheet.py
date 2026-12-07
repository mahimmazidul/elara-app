from PIL import Image, ImageDraw
import os, json
src = 'docs/screenshots'
order = ['today','today-dark','today-action','today-action-dark','calendar','calendar-dark',
         'calendar-detail','insights','settings','settings-dark','settings-privacy',
         'preferences','about','settings-cycle-mode','today-menstrual','today-follicular',
         'today-ovulatory','today-luteal','today-paused-after-birth','today-paused-after-loss',
         'today-hormonal-contraception','how-sure','phase-0-primitives','tablet']
W, COLS = 300, 6
ims=[]
for name in order:
    p=os.path.join(src,name+'.png')
    if not os.path.exists(p): continue
    im=Image.open(p).convert('RGB')
    im=im.resize((W,int(im.height*W/im.width)))
    ims.append((name,im))
h=max(i.height for _,i in ims)
rows=(len(ims)+COLS-1)//COLS
LABEL=26
sheet=Image.new('RGB',(COLS*(W+8)+8, rows*(h+LABEL+8)+8),'#efece5')
d=ImageDraw.Draw(sheet)
for k,(name,im) in enumerate(ims):
    c,r=k%COLS,k//COLS
    x=8+c*(W+8); y=8+r*(h+LABEL+8)
    sheet.paste(im,(x,y))
    d.text((x+4,y+h+6), name.replace('-',' '), fill='#5a5550')
sheet.save(os.path.join(src,'contact-sheet.png'))
print('contact sheet rebuilt from', len(ims), 'screenshots', sheet.size)

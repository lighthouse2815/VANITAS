local sprite=Sprite(162,120,ColorMode.RGB)
local layer=sprite.layers[1]
layer.name="Idle ronin"
local n=0
local image, first, tag, existing
first=n+1
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_s_0.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_s_1.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_s_2.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_s_3.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_s_4.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_s_5.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
tag=sprite:newTag(first,n)
tag.name="idle_s"
first=n+1
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_se_0.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_se_1.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_se_2.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_se_3.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_se_4.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_se_5.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
tag=sprite:newTag(first,n)
tag.name="idle_se"
first=n+1
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_e_0.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_e_1.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_e_2.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_e_3.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_e_4.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_e_5.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
tag=sprite:newTag(first,n)
tag.name="idle_e"
first=n+1
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_ne_0.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_ne_1.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_ne_2.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_ne_3.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_ne_4.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_ne_5.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
tag=sprite:newTag(first,n)
tag.name="idle_ne"
first=n+1
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_n_0.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_n_1.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_n_2.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_n_3.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_n_4.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_n_5.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
tag=sprite:newTag(first,n)
tag.name="idle_n"
first=n+1
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_nw_0.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_nw_1.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_nw_2.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_nw_3.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_nw_4.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_nw_5.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
tag=sprite:newTag(first,n)
tag.name="idle_nw"
first=n+1
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_w_0.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_w_1.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_w_2.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_w_3.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_w_4.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_w_5.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
tag=sprite:newTag(first,n)
tag.name="idle_w"
first=n+1
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_sw_0.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_sw_1.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_sw_2.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_sw_3.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=16/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_sw_4.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
n=n+1
if n>1 then sprite:newEmptyFrame() end
image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/registered/frames/idle_sw_5.png"}
existing=layer:cel(n)
if existing then sprite:deleteCel(existing) end
sprite:newCel(layer,n,image,Point(0,0))
sprite.frames[n].duration=14/60
tag=sprite:newTag(first,n)
tag.name="idle_sw"
sprite:saveAs("/home/lighthouse2815/Projects/VANITAS/art_source/ronin/idle/ronin-idle.aseprite")
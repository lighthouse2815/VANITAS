local data=json.decode(io.open("/home/lighthouse2815/Projects/VANITAS/art_source/ronin/face-motion/clips.json", "r"):read("*a"))
local sprite=Sprite(260,192,ColorMode.RGB)
local layer=sprite.layers[1]
layer.name="Ronin — mặt rõ hơn"
local count=0
local ranges={}
local names={} for name,_ in pairs(data.clips) do table.insert(names,name) end table.sort(names)
for _,name in ipairs(names) do
 local clip=data.clips[name]
 local first=count+1
 for i,index in ipairs(clip.frames) do
  count=count+1
  if count>1 then sprite:newEmptyFrame() end
  local image=Image{fromFile="/home/lighthouse2815/Projects/VANITAS/art_source/ronin/face-motion/"..data.frames[index+1].file}
  local old=layer:cel(count) if old then sprite:deleteCel(old) end
  sprite:newCel(layer,count,image,Point(0,0))
  sprite.frames[count].duration=clip.ticks[i]/60
 end
 table.insert(ranges,{name=name,first=first,last=count})
end
for _,range in ipairs(ranges) do
 local tag=sprite:newTag(range.first,range.last) tag.name=range.name
end
sprite:saveAs("/home/lighthouse2815/Projects/VANITAS/art_source/ronin/face-motion/ronin-face-motion.aseprite")
app.activeSprite=sprite

# Tài nguyên hình ảnh VANITAS

Ba ảnh dưới đây được tạo mới bằng công cụ imagegen tích hợp trong phiên làm việc,
không dùng hình ảnh trích từ reel tham khảo làm asset trong game.
Không cần cài công cụ tạo ảnh hoặc SDK để chạy dự án.

- `characters/knight.png`: sprite sheet RGBA 1254 × 1254, bốn hàng hướng
  xuống, trái, phải, lên; mỗi hàng có bốn pha đi bộ.
- `characters/knight_frames.tres`: AtlasTexture chia theo kích thước thực tế,
  với animation đi bộ và đứng yên cho cả bốn hướng. Ảnh gốc được giữ nguyên.
- `materials/temple_stone.png`: texture gạch đá dùng cho tường và cửa vòm.
- `materials/flagstone.png`: texture phiến đá lớn dùng cho sàn đại sảnh.
- `materials/stone.tres`, `floor.tres`, `limestone.tres`: ba nhóm vật liệu
  cho tường, sàn và đá chạm; dùng chung normal map `stone_normal.tres`.
  Đá chạm dùng NoiseTexture2D/FastNoiseLite có sẵn trong Godot.
- Lửa dùng QuadMesh, NoiseTexture2D, shader `shaders/flame.gdshader` và
  AnimationPlayer; bóng chân dùng shader nhỏ
  `shaders/ground_shadow.gdshader`.

## Prompt phiến đá sàn

Use case: stylized-concept. Asset type: seamless albedo texture for an original 3D dark fantasy temple floor in VANITAS. One square 1024x1024 material texture viewed exactly straight down, orthographic, filling the whole image. Very large worn slate flagstones, irregular polygonal slabs and subtle angular cracks, varied stone sizes, a few chipped corners, very thin dark mortar seams, cold desaturated blue charcoal gray. Ancient ceremonial stone paving, believable mineral grain and restrained natural color variation. Texture should read as large heavy paving slabs, clearly distinct from small rectangular wall bricks. Flat neutral diffuse lighting, no baked directional light, no strong highlights, no cast shadows. Matte dry rough stone. Seamless repeat across all four edges. No circular emblem, no runes, no text, no objects, no perspective, no border, no watermark.

## Prompt sprite nhân vật

Use case: stylized-concept. Asset type: production-ready transparent pixel-art character spritesheet for an original dark fantasy HD-2D Godot game named VANITAS. Create one square 1024x1024 image with EXACTLY 4 columns and 4 rows of equal 256x256 cells, NO borders, NO labels. Each of the 16 cells shows the SAME original wandering knight: small chibi proportions, pale silver weathered enclosed helmet with a narrow dark face slit, dark blue charcoal cloak, muted crimson scarf, worn leather boots, small sheathed sword. Readable silhouette and bright silver helmet against a dark environment. Crisp deliberately chunky pixel art, restrained palette, no antialiasing, not a painted illustration. View slightly from above, suitable for a 3D floor viewed by a camera tilted downward about 35 degrees. Row 1: south/front-facing 4-frame walking cycle (contact, passing, opposite contact, passing). Row 2: west/left-facing 4-frame walking cycle. Row 3: east/right-facing 4-frame walking cycle. Row 4: north/back-facing 4-frame walking cycle. Consistent character design, scale and registration in every cell: feet baseline at local y=224, head top near local y=32, local horizontal center x=128. Entire character including equipment stays within local x=40..216, y=24..232. Four columns are animation phases, not different characters. Absolutely transparent background including all gaps between limbs and between frames, no ground plane, no ground shadow, no grid, no text, no watermark. Do not reproduce a character from an existing game.

## Prompt vật liệu đá

Use case: stylized-concept. Asset type: seamless tileable albedo texture for the floor and walls of an original dark fantasy temple in a Godot game. Create a square 1024x1024 orthographic surface texture, viewed exactly perpendicular with no perspective, no surrounding scene. Large ancient charcoal blue-gray stone slabs arranged in a staggered masonry pattern, irregular worn chipped edges, very narrow dark mortar joints, subtle pores, fine fissures and scattered tiny desaturated lichen flecks. Heavy weathered medieval temple stone, believable detailed material, muted color variation, matte dry surface. Flat neutral diffuse lighting so the game engine can supply lighting; no directional highlights, no cast shadows, no orange firelight baked into texture. Seamless on all four edges, intended for repeated tiling at 2 to 3 meters per tile. No objects, no symbols, no text, no watermark. This is a material texture, not a screenshot or concept illustration.

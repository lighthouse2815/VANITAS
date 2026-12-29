# Tài nguyên hình ảnh VANITAS

## Kiến trúc Blender

- `models/temple_column.glb`: cột có rãnh dọc, chân/đầu cột nhiều lớp và đai
  đồng; khoảng 5.308 tam giác trước khi Godot tạo LOD.
- `models/sanctum_arch.glb`: cửa vòm gồm các khối đá ghép và viên khóa vòm;
  khoảng 3.132 tam giác trước khi Godot tạo LOD.
- Nguồn: `art_source/temple_architecture.blend`, gồm hai scene riêng. Model
  được dựng mới trong Blender 5.3.1 bằng `tools/build_architecture.py`, không
  lấy model từ game tham khảo hoặc thêm thư viện ngoài.
- `scripts/import_architecture.gd` dùng EditorScenePostImport để gán vật liệu
  `CarvedStone` sang `limestone.tres`, `Masonry` sang `stone.tres`. Đồng giữ
  vật liệu PBR xuất từ Blender.
- Model chỉ thay hình ảnh; các khối CSG cũ được ẩn và tiếp tục làm va chạm.
  `tests/architecture_test.gd` so sánh các điểm tiếp xúc đã ghi từ bản cũ.

## Thành phố Blender

- `models/city/`: tám model `townhouse`, `cottage`, `inn`, `market_stall`,
  `cypress`, `street_lamp`, `city_fountain` và `cathedral` ở định dạng `.glb`.
- Nguồn `art_source/city.blend` giữ mỗi model trong một scene riêng;
  `tools/build_city.py` dựng lại và xuất bằng Blender CLI. Toàn bộ hình học
  được dựng mới, dùng chung model cho các dãy nhà và đèn.
- Tham khảo bố cục/màu từ [video thành phố người dùng gửi](https://www.facebook.com/share/v/1AbxNKKWB4/):
  mái xanh, khung gỗ, quảng trường, chợ, kênh, nhà thờ và đèn đêm. Không dùng
  frame, model hay texture trích từ clip làm tài nguyên của game.
- Bộ import gán `CityStone` sang `city_stone.tres`, `WarmPlaster` sang
  `city_plaster.tres`, `BlueSlate` sang `city_roof.tres` và `WindowGlow` sang
  `city_windows.tres`. Mái/tường dùng NoiseTexture2D và FastNoiseLite có sẵn;
  đá tái sử dụng texture của dự án. Vật liệu cửa sổ dùng chung để đổi độ sáng
  theo đồng hồ; OmniLight3D ở từng cột đèn chiếu sáng mặt đường.
- Kênh và mặt nước đài phun dùng `shaders/canal_water.gdshader`; tia nước dùng
  CPUParticles3D. Va chạm thành phố dùng CSGBox3D và BoxShape3D trong scene,
  không dùng collider phức tạp từ toàn bộ mesh.

## Bộ kiến trúc HD-2D ven kênh

- `models/city/terraced/`: nhà hai tầng `canal_townhouse`, cầu vòm
  `canal_bridge`, cầu thang `terrace_stairs`, đèn `ornate_lamp` và đoạn
  lan can `terrace_rail`. Nguồn biên tập `art_source/city_terraced.blend`.
- Dựng bằng `tools/build_city.py -- --terraced-kit` qua Blender; chế độ này
  chỉ xuất bộ mới, giữ nguyên các model thành phố cũ. Thiết kế dựa trên
  concept đã duyệt trong `art_source/city_style/terraced/`.
- `materials/terraced/` dùng StandardMaterial3D, texture đá sẵn có và normal
  map NoiseTexture2D; shader/material nguồn được gán qua import như bộ cũ.
  Mái giữ màu từng viên ngói qua vertex color. Không dùng ảnh concept làm
  texture hoặc mặt phẳng thay thế kiến trúc 3D.

## Ảnh raster

Các ảnh dưới đây được tạo mới bằng công cụ imagegen tích hợp trong phiên làm việc,
không dùng hình ảnh trích từ reel tham khảo làm asset trong game.
Không cần cài công cụ tạo ảnh hoặc SDK để chạy dự án.

- `characters/knight.png`: sprite sheet RGBA 1254 × 1254, bốn hàng hướng
  xuống, trái, phải, lên; mỗi hàng có bốn pha đi bộ.
- `characters/knight_run.png`: sprite sheet RGBA 1254 × 1254, cùng thứ tự
  bốn hướng, mỗi hướng bốn pha chạy. Tạo bằng imagegen tích hợp với bộ đi bộ
  làm ảnh tham chiếu để giữ thiết kế giáp, mũ, khăn đỏ và áo choàng. Tư thế chạy
  có sải chân rộng, pha co chân và thân nghiêng; không trích sprite từ video.
- `characters/knight_walk_diagonal.png`, `knight_run_diagonal.png`: hai sheet
  RGBA 1254 × 1254 đi/chạy chéo, mỗi sheet bốn hàng, mỗi hàng bốn pha. Thứ tự
  hàng: xuống phải, xuống trái, lên phải, lên trái. Hai hướng đi lên dùng góc
  nhìn sau của mũ và áo choàng, hai hướng đi xuống dùng góc nhìn trước.
  Tạo bằng imagegen tích hợp, dùng sprite VANITAS làm tham chiếu thiết kế.
- `characters/knight_frames.tres`: AtlasTexture chia theo kích thước thực tế,
  với animation đi bộ/đứng yên và chạy cho cả tám hướng. Đi bộ 8 fps, chạy
  12 fps ở tốc độ đầy đủ; tốc độ phát được điều chỉnh theo chuyển động thực.
  Giữ pha bước khi đổi hướng hoặc chuyển đi/chạy. Ảnh đi bộ gốc được giữ nguyên.
- `characters/ronin/katana_sheathed.png`, `katana_drawn.png`: hai tư thế
  nữ kiếm sĩ ronin đã được người dùng duyệt, PNG RGBA 314 × 314, nhân vật
  cao 251 px. Tạo/chỉnh bằng imagegen tích hợp, lấy mặt và tóc Ishmael LCD
  từ kho người dùng làm tham chiếu; trang phục ronin đen chàm và katana
  được thiết kế theo yêu cầu. Nguồn Aseprite, master đã chốt, prompt và
  provenance nằm trong `art_source/ronin/`.
- `characters/ronin/states.tres`: hai trạng thái tĩnh `sheathed` và `drawn`,
  mỗi trạng thái một frame không lặp, đang dùng cho nhân vật điều khiển.
  Metadata offset căn cùng gốc chân khi đổi trạng thái; script lật hình
  trái/phải theo hướng di chuyển/ngắm. Chưa có bộ tám hướng, frame đi/chạy,
  animation rút/tra kiếm hoặc lưới pixel cuối đã xác minh.
- `characters/ash_wraith.png`: sprite RGBA quỷ tro gốc, giữ làm tham chiếu thiết kế.
- `characters/ash_wraith_combat.png`: atlas RGBA 1256 × 1256 đã được người dùng
  duyệt, xuất từ nguồn `art_source/ash_wraith/ash-wraith-combat.aseprite` bằng
  Aseprite. Bộ hình được tạo bằng imagegen tích hợp, dùng quỷ tro gốc làm tham
  chiếu; gồm 16 frame lướt, lấy đà, quét tay và tan thành tro, ô 314 × 314.
- `characters/ash_wraith_frames.tres`: AnimatedSprite3D dùng idle một frame,
  move lặp 0,64 giây, windup/attack không lặp và bám thời gian AI 0,65/0,18 giây.
  Death không lặp dài 0,6 giây; xóa node khi phát hết animation. Giữ bob bằng
  AnimationPlayer và phản hồi trúng đòn bằng Tween. Nguồn, prompt và metadata
  được lưu trong `art_source/ash_wraith/`. Cung chém của người chơi vẫn dùng
  kiếm 3D và AnimationPlayer.
- `materials/temple_stone.png`: texture gạch đá dùng cho tường và cửa vòm.
- `materials/flagstone.png`: texture phiến đá lớn dùng cho sàn đại sảnh.
- `materials/stone.tres`, `floor.tres`, `limestone.tres`: ba nhóm vật liệu
  cho tường, sàn và đá chạm; dùng chung normal map `stone_normal.tres`.
  Đá chạm dùng NoiseTexture2D/FastNoiseLite có sẵn trong Godot.
- Lửa dùng QuadMesh, NoiseTexture2D, shader `shaders/flame.gdshader` và
  AnimationPlayer; bóng chân dùng shader nhỏ
  `shaders/ground_shadow.gdshader`.
- Katana nằm trong sprite ronin; bộ kiếm BoxMesh cũ được giữ trong scene
  nhưng ẩn. Cung chém dùng PlaneMesh và shader `shaders/slash.gdshader`.

## Prompt đi chéo

Use case: precise-object-edit. Asset type: transparent RGBA WALKING spritesheet extending the original VANITAS knight to diagonal directions. Input image is the identity/style/scale reference only: the existing cardinal walking sheet. Draw a NEW square sheet with EXACTLY FOUR equal rows and FOUR equal columns, sixteen separate complete sprites, four frames per row. Keep precisely the same original knight: weathered silver enclosed helmet, narrow black visor slit, charcoal navy ragged cloak, burgundy scarf, brown boots, belt and sheathed sword. Same pixel-art clusters, dark outline, camera elevated about 35 degrees and character size relative to each cell. CRITICAL: ALL views must be DIAGONAL, genuinely redrawn three-quarter views, NOT cardinal views or rotated flat sprites. Row 1: SOUTHEAST, walking toward lower RIGHT of screen, FRONT-RIGHT three-quarter view, visor and chest visible, helmet face pointing bottom-right. Row 2: SOUTHWEST, toward lower LEFT, FRONT-LEFT three-quarter view, visor and chest visible, helmet face bottom-left. Row 3: NORTHEAST, toward upper RIGHT, REAR-RIGHT three-quarter view, back of helmet and cloak dominate, small right side of helmet visible, NO full front visor or chest. Row 4: NORTHWEST, toward upper LEFT, REAR-LEFT three-quarter view, back helmet/cloak dominate with small left side visible, NO full front visor/chest. Every frame within a row faces the SAME diagonal. Columns are a restrained WALK cycle: right-foot contact, passing upright, left-foot contact, opposite passing. Arms swing opposite legs, feet follow the diagonal ground plane, cloak subtly changes between frames. Ensure opposite feet advance in columns 1 and 3. Keep each sprite's body centered consistently in its cell; same scale as reference (helmet top about 14% cell height, grounded feet baseline about 94%); no cumulative frame drift. No new equipment, no white-haired person, no redesign, no motion trails, no ground shadow, no text, labels, grid or background. Actual transparent alpha everywhere between sprites, crisp pixel edges. This sheet contains ONLY the four missing diagonal directions; do not include pure front, profile or pure back views.

## Prompt chạy chéo

Use case: precise-object-edit. Asset type: transparent RGBA diagonal RUN spritesheet for the original VANITAS knight. Input image 1 is the DIAGONAL walking sheet to edit; image 2 is the cardinal running sheet as a RUN POSE and identity reference. Make a new companion square sheet of exactly FOUR equal rows and FOUR equal columns, 16 complete sprites. Keep the exact diagonal views and row layout of image 1. Row 1 SOUTHEAST/down-right FRONT-RIGHT three-quarter view; row 2 SOUTHWEST/down-left FRONT-LEFT three-quarter; row 3 NORTHEAST/up-right REAR-RIGHT three-quarter with back of helmet and cloak dominant; row 4 NORTHWEST/up-left REAR-LEFT three-quarter with back helmet/cloak dominant. All frames within each row face the same diagonal. Do not substitute cardinal front, pure back or profile views. Change WALK into energetic RUN poses matching image 2: longer splayed stride, visibly bent knees, folded rear leg, pumping elbows, torso leans into travel, scarf/cloak trail and flutter with the stride. Columns: right-foot contact, first airborne passing with tucked rear leg, left-foot contact with opposite arm, opposite airborne passing. Ensure two opposite contacts, not repeated identical legs. Keep identity: silver enclosed weathered helmet, black visor slit, navy charcoal ragged cloak, burgundy scarf, leather boots, belt and sheathed sword. Keep pixel cluster style, black outline, camera elevation, scale and registration identical to image 1; helmet size same, top about 14% cell height, grounded feet baseline about 94% cell height; flight feet slightly raised, head stable; no per-frame zoom or drift. Existing original character only; no additional equipment or redesign. Transparent alpha background, padding between all sprites, no grid, no labels, no text, no motion lines, no shadow, no environment. Crisp pixel art, not painterly. Draw actual new run limb poses rather than rotating or stretching the walking sprite.

## Prompt animation chạy

Use case: precise-object-edit. Asset type: transparent RGBA running animation spritesheet for the existing original VANITAS game knight. Edit target: the supplied 4-by-4 walking spritesheet. Create a NEW companion 4-by-4 RUN spritesheet, preserving the canvas aspect ratio, the exact four rows and four columns, same character identity, same helmet shape and slit, silver armor, charcoal navy ragged cloak, burgundy scarf, leather boots, belt and sheathed sword, same pixel cluster size, dark outline and restrained palette. Row order MUST remain: row 1 facing SOUTH toward viewer; row 2 facing WEST/left; row 3 facing EAST/right; row 4 facing NORTH away from viewer. All four frames in each row face the SAME direction. The four columns are one smooth looping RUN cycle: 1 right-foot contact with other knee folded behind, 2 flight/passing with lifted knee and folded rear leg, 3 opposite left-foot contact with opposite arm forward, 4 opposite flight/passing. Make poses visibly distinct from walking: longer energetic stride, bent knees, elbows pumping, torso leaning about 10-15 degrees in travel direction in side views, cloak and scarf trailing behind and fluttering differently between contact and flight frames. Same slight elevated three-quarter pixel-art camera as reference. Keep helmet and torso size consistent with reference, no new equipment. Match the existing center and ground registration in every equal cell; for a conceptual 256-square cell, grounded feet baseline y=224, character roughly x=40..216 y=32..224, flight frames feet only 3-5 pixels higher; each sprite complete with padding and no bleed into adjacent cells. No arbitrary rotation of a standing pose: actually redraw bent arms and legs as a running cycle. Genuinely TRANSPARENT background throughout, no checkerboard painted in, no ground shadow, no scene, no labels, no grid or dividing lines, no text, no motion trails. Crisp pixel art, no blur, no painterly shading. This is the SAME original knight from the supplied reference, not the white-haired character from a different game.

## Prompt quỷ tro

Use case: stylized-concept. Asset type: transparent pixel-art enemy sprite for an original HD-2D dark fantasy game, VANITAS. One original lesser ash wraith, small chibi proportions, facing the viewer with a slightly elevated three-quarter game view, full body and silhouette visible. A squat floating charcoal-gray ragged robe, a pale cracked bone mask with two small warm amber eye lights, bronze scraps and a faint ember in its chest, short clawed arms, tattered smoky lower hem. This is a small regular enemy, not a giant boss, not a human knight. Crisp chunky low-resolution pixel-art style, clear light/dark clusters and dark outline, restrained palette, readable against a blue-gray stone floor. Keep dark cloth midtones readable, not a solid black silhouette. Center the single creature on a square 1024x1024 transparent canvas, occupying about 65 percent of the canvas height, with generous clear space on all sides. Front-facing idle stance, no attack effects, no environment, no ground plane, no cast ground shadow, no text, no health bar, no watermark. Genuinely transparent background and gaps between limbs. Original design, do not reproduce a character from an existing game.

## Prompt phiến đá sàn

Use case: stylized-concept. Asset type: seamless albedo texture for an original 3D dark fantasy temple floor in VANITAS. One square 1024x1024 material texture viewed exactly straight down, orthographic, filling the whole image. Very large worn slate flagstones, irregular polygonal slabs and subtle angular cracks, varied stone sizes, a few chipped corners, very thin dark mortar seams, cold desaturated blue charcoal gray. Ancient ceremonial stone paving, believable mineral grain and restrained natural color variation. Texture should read as large heavy paving slabs, clearly distinct from small rectangular wall bricks. Flat neutral diffuse lighting, no baked directional light, no strong highlights, no cast shadows. Matte dry rough stone. Seamless repeat across all four edges. No circular emblem, no runes, no text, no objects, no perspective, no border, no watermark.

## Prompt sprite nhân vật

Use case: stylized-concept. Asset type: production-ready transparent pixel-art character spritesheet for an original dark fantasy HD-2D Godot game named VANITAS. Create one square 1024x1024 image with EXACTLY 4 columns and 4 rows of equal 256x256 cells, NO borders, NO labels. Each of the 16 cells shows the SAME original wandering knight: small chibi proportions, pale silver weathered enclosed helmet with a narrow dark face slit, dark blue charcoal cloak, muted crimson scarf, worn leather boots, small sheathed sword. Readable silhouette and bright silver helmet against a dark environment. Crisp deliberately chunky pixel art, restrained palette, no antialiasing, not a painted illustration. View slightly from above, suitable for a 3D floor viewed by a camera tilted downward about 35 degrees. Row 1: south/front-facing 4-frame walking cycle (contact, passing, opposite contact, passing). Row 2: west/left-facing 4-frame walking cycle. Row 3: east/right-facing 4-frame walking cycle. Row 4: north/back-facing 4-frame walking cycle. Consistent character design, scale and registration in every cell: feet baseline at local y=224, head top near local y=32, local horizontal center x=128. Entire character including equipment stays within local x=40..216, y=24..232. Four columns are animation phases, not different characters. Absolutely transparent background including all gaps between limbs and between frames, no ground plane, no ground shadow, no grid, no text, no watermark. Do not reproduce a character from an existing game.

## Prompt vật liệu đá

Use case: stylized-concept. Asset type: seamless tileable albedo texture for the floor and walls of an original dark fantasy temple in a Godot game. Create a square 1024x1024 orthographic surface texture, viewed exactly perpendicular with no perspective, no surrounding scene. Large ancient charcoal blue-gray stone slabs arranged in a staggered masonry pattern, irregular worn chipped edges, very narrow dark mortar joints, subtle pores, fine fissures and scattered tiny desaturated lichen flecks. Heavy weathered medieval temple stone, believable detailed material, muted color variation, matte dry surface. Flat neutral diffuse lighting so the game engine can supply lighting; no directional highlights, no cast shadows, no orange firelight baked into texture. Seamless on all four edges, intended for repeated tiling at 2 to 3 meters per tile. No objects, no symbols, no text, no watermark. This is a material texture, not a screenshot or concept illustration.

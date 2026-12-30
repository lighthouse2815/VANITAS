# Vật liệu Godot cho các mesh Octopath còn thiếu

Các công cụ này dựng vật liệu phù hợp Godot/VANITAS và scene bao ngoài,
không phục hồi nguyên graph shader Unreal. File glTF/BIN, material đã khôi
phục và báo cáo recovery nguồn được giữ nguyên.

## Chuẩn bị bản duyệt

Yêu cầu Python chuẩn, Godot hiện có và thư mục UE Viewer export cục bộ như
quy trình trong `assets/octopath/README.md`. Không thêm dependency.

```bash
python3 tools/prepare_octopath_materials.py EXPORT_DIRECTORY art_source/proposals/octopath-materials-v1
godot --headless --path . --script tools/build_octopath_materials.gd -- res://art_source/proposals/octopath-materials-v1/plan.json
godot --path . res://art_source/proposals/octopath-materials-v1/closeup.tscn
```

Chọn tên thư mục mới nếu đã có proposal; công cụ chuẩn bị không ghi đè
`plan.json` đang tồn tại. `gallery.tscn` xem cả bộ, `closeup.tscn` xem mẫu đại
diện. Các scene mẫu chỉ đổi tỷ lệ/vị trí/hướng trình bày, không đổi asset gốc.

## Phạm vi

Với bộ dữ liệu hiện tại: 45 model, 11 material, thuộc các nhóm nước (14), thác
(3), kính (14), gương (1), nền hai lớp (8), đá (4), lá có mask (1).

- Nước dùng shader `natural_stream` sẵn có, tắt fade mép UV cho mesh đạo cụ;
  kính/gương dùng `StandardMaterial3D`, đá và thác tái dùng material hiện có.
- Nền dùng hai texture nguồn với phép trộn và phép chiếu thế giới mới; đây
  là bản dựng cho Godot, không phải weight map gốc. Lá dùng albedo và mask
  nguồn, lấy kênh R của mask.
- Không thay source mesh, UV, actor, collision, map hoặc đồng hồ ngày đêm.
- Chỉ ghi đè surface đang thiếu material. Công cụ kiểm tra số surface,
  từ chối ghi đè material có sẵn và xác nhận override sau khi tải lại scene.
- Chỉ tắt bóng đổ khi toàn bộ surface của một mesh là nước/thác/kính;
  khung gỗ/đá của mesh nhiều material vẫn giữ bóng.
- Shader nước cũ giữ mặc định `fade_uv_edges=true`, `opacity=0.97`.
  Hai tham số mới không đổi cấu hình các material hiện tại của thành phố.

Không có khúc xạ, phản chiếu gương theo mặt phẳng hay hiệu ứng gameplay gốc.
Gương phản chiếu môi trường; mesh FX còn thiếu định nghĩa hiệu ứng không
được gán material phỏng đoán để tính là hoàn tất.

## Bàn giao và duyệt

`plan.json` lưu nguồn/nhóm vật liệu và những mẫu chưa xử lý. `build-report.json`
ghi 45 scene đã dựng và xác minh sau khi lưu/tải lại. Nguồn texture và tên
surface giữ trong bindings của từng model.

Đặt `REVIEW.md` ghi **CHỜ NGƯỜI DÙNG DUYỆT**, kèm ảnh PNG chụp Godot trong
proposal. Chỉ áp bộ material/scene này vào thư viện runtime sau khi được
duyệt trong chat chính theo `AGENTS.md`; không commit asset chờ duyệt.

## Bổ sung normal map

```bash
python3 tools/prepare_octopath_normals.py EXPORT_DIRECTORY art_source/proposals/octopath-normals-v2
godot --headless --path . --script tools/build_octopath_materials.gd -- res://art_source/proposals/octopath-normals-v2/plan.json
godot --path . res://art_source/proposals/octopath-normals-v2/comparison.tscn
```

Công cụ chỉ nhận thư mục proposal mới. Nó dùng lại parser tham chiếu/kế thừa
vật liệu, chọn các master có `NormalMap` trên UV0, kiểm tra ColorMap đang dùng,
normal/tangent/UV của mesh và đọc `NormalIntensity` từ nguồn. Vật liệu nhiều
lớp, world projection, snow, spline, foliage và FX được ghi vào `pending`.
Danh sách này đếm **surface chưa nâng cấp**, không phải số model bị lỗi import.

Bộ dữ liệu hiện tại có 3.252 model được bổ sung normal map, 635 material và
387 texture normal riêng. Trong đó 337 model vẫn có surface dùng master khác,
được giữ nguyên và ghi trong `unresolved`. Đây không phải bản phục hồi đầy đủ
shader Unreal của các model đó.

Do `art_source/.gdignore` chặn import tự động, script dùng Godot trong một
project tạm để nhập PNG bằng chế độ lossless, tạo mipmap và bật
`process/normal_map_invert_y`. Giữ `.ctex` làm trung gian trong proposal rồi
lưu `ImageTexture` `.res` có nén lossless bằng Godot. Material chỉ tham chiếu
`.res`, dùng được độc lập với cache import và có dependency rõ khi export.
Không sửa PNG hoặc `.import` của thư viện đang dùng. `normal_imports` lưu nguồn,
SHA-256 và thiết lập nhập. Godot dùng normal map kiểu OpenGL, cần đổi hướng
Y cho normal map DirectX từ nguồn Unreal; xem [tài liệu Godot](https://docs.godotengine.org/en/latest/tutorials/3d/standard_material_3d.html#normal-map).

Builder sao chép `StandardMaterial3D` của model đã chuyển, chỉ bổ sung normal
texture và cường độ; giữ albedo, alpha, culling và các thiết lập còn lại. Nó
từ chối nâng cấp nếu tên material, ColorMap hoặc số surface khác kế hoạch,
hay nguồn đã có normal map. File glTF/BIN và báo cáo recovery không thay đổi.
Tên đối chiếu tính đến việc importer Godot bỏ hậu tố `_Alpha`; thiết lập
alpha được sao chép từ material đã import, không suy lại từ tên.

`gallery.tscn` hiển thị tối đa 49 mẫu; `closeup.tscn` chọn các đạo cụ tiêu biểu.
`comparison.tscn` đặt từng cặp màu cơ bản / thêm normal dưới cùng ánh sáng.
Toàn bộ wrapper vẫn được dựng và tải lại, không giới hạn ở các mẫu xem trước.

Chưa gán `MaskMap` thành ORM hoặc phát sáng: metadata hiện không xác định
chắc thứ tự kênh và cách graph/giờ ngày đêm sử dụng chúng. Những phần đó cần
bản dựng riêng; không suy ra kênh chỉ từ tên texture.

## Đã tích hợp vào runtime

Người dùng đã chỉ thị tự làm, không cần chờ duyệt proposal trong chat.
Đã chuyển hai bộ vào `assets/octopath/material_adaptations/environment/` và
`assets/octopath/material_adaptations/normals/`; các tham chiếu proposal được
đổi thành đường dẫn runtime. Chỉ giữ ImageTexture `.res` dùng thực tế, không
đưa `.ctex` trung gian hoặc cache import vào thư viện. Xem README tại thư mục
runtime để chọn scene và đọc giới hạn. Chưa tự thay bố cục màn chơi hiện tại.

## Mẫu mesh sét từ tham chiếu particle

`tools/prepare_octopath_lightning.py EXPORT_DIRECTORY PARTICLE_JSON PROPOSAL_DIRECTORY`
đọc JSON do helper UAssetAPI có sẵn xuất từ `FxPS_Btl_Tar_Thunder_All_A.uasset`.
Dùng helper hai đối số (`dotnet run --project tools/octopath_metadata -- ASSET JSON`)
rồi builder vật liệu hiện có. Không commit dump JSON thô.
Công cụ đi qua Emitters → LODLevels → TypeDataModule/RequiredModule, chỉ nhận
LOD đang bật, mesh thuộc recovery và bOverrideMaterial=true. Nó từ chối
material lạ hoặc nhiều variant khác nhau cho cùng mesh.

Đã tích hợp ba mesh, hai ShaderMaterial tại
`assets/octopath/material_adaptations/fx_lightning/`. Đây là lớp hiển thị
texture cuộn với opacity, không phải toàn bộ đòn sét. README tại đó ghi rõ
công thức Godot và các phần particle chưa chuyển; báo cáo nguồn giữ nguyên.

## Playback cho lớp mesh sét

Chuẩn bị recipe bằng `python3 tools/prepare_octopath_lightning_playback.py PARTICLE_JSON NEW_PROPOSAL_DIRECTORY`.
Dựng scene bằng `godot --headless --path . --script tools/build_octopath_lightning_playback.gd -- res://art_source/proposals/NEW_PROPOSAL_DIRECTORY/recipe.json`.
Dùng cùng JSON nguồn đã đọc bằng UAssetAPI cho lượt liên kết mesh/material.
Công cụ xác minh lại particle system, LOD đang bật, mesh và material trước
khi đọc delay, burst/rate, lifetime và bảng baked màu/alpha.

Scene runtime: `assets/octopath/material_adaptations/fx_lightning/playback.tscn`.
Script `scripts/octopath_lightning_playback.gd` điều phối CPUParticles3D native,
có play/stop, autoplay và finished; không thêm dependency. Shader chỉ nhân
particle COLOR khi được bật tường minh, các mẫu tĩnh giữ mặc định cũ.
Xem `PLAYBACK.md` cạnh scene để biết công thức lịch phát, kích thước trình bày
và các module chưa chuyển. Đây vẫn là bản chuyển một phần hiệu ứng.

## StartSize, SizeMultiplyLife và local location

Thêm `--source-layout` sau hai đối số của prepare_octopath_lightning_playback.py
để đọc vector constant/uniform và các bảng kích thước theo tuổi hạt. Builder
hiện có nhận recipe này và dùng CPUParticles3D split_scale/Curve X,Y,Z.
StartSize và uniform size multiplier lấy mẫu lúc build với seed trong recipe;
29 hạt được tách thành 29 node native, không viết bộ mô phỏng particle riêng.

Scene `fx_lightning/source_layout.tscn` là lựa chọn riêng, không thay nội dung
playback.tscn trước đó. Xem LAYOUT.md cạnh scene để đọc quy đổi trục/đơn vị,
local location đã chuyển và các module phân bố/xoay chưa được chuyển.

## Xoay ban đầu và xoay theo thời gian

Dùng `--source-rotation` thay `--source-layout` để giữ kích thước/local location
và đọc thêm StartRotation/StartRotationRate. Builder tạo AnimationPlayer với
track Euler tuyến tính, chỉ hỗ trợ rate trục Z nguồn; mẫu ba trục được từ chối.
Scene mới `fx_lightning/rotation_layout.tscn` dùng cùng script play/stop, tự
khởi động lại animation khi replay và dừng animation khi hủy lượt phát.
Xem ROTATION.md cạnh scene về quy đổi Euler, sampling lúc build và giới hạn.

## Quét toàn bộ liên kết mesh/material của particle

Helper hiện có hỗ trợ:

```bash
dotnet run --project tools/octopath_metadata -- PARTICLE_DIRECTORY LINKS_JSON ERRORS_JSON --particle-links
python3 tools/prepare_octopath_fx_library.py EXPORT_DIRECTORY LINKS_JSON NEW_PROPOSAL_DIRECTORY
```

Helper đi từ ParticleSystem.Emitters đến LODLevels, chỉ nhận LOD reachable,
đang bật, có TypeData.Mesh và bOverrideMaterial=true; đọc Material ở
RequiredModule cùng LOD. Không suy luận liên kết từ việc cùng xuất hiện trong
imports. Lỗi đọc có source và lý do riêng; không tính là đã chuyển.

Preparer tạo từng biến thể mesh-material riêng, không gom mọi material của
một mesh thành một bản. Chỉ xử lý họ FxMi_DpBasetexOpaDepfadeMdl_A có
BaseTexture và OpacityTexture bật tường minh, blend translucent. Dùng shader
mesh_fx đã có, không khôi phục graph Unreal hoặc behavior particle. Blend
khác, master khác và slot có material sẵn được ghi pending. Base rotation
đã có tham số riêng, mặc định 0 giữ cách hiển thị các bộ cũ.

Bộ runtime cuối tại `assets/octopath/material_adaptations/fx_library/`: 37 biến
thể, 27 material, 14 mesh nguồn; giữ wrapper riêng cho mỗi cặp mesh/material.
`remaining-work.json` liệt kê 24 mesh chưa có bản thích ứng, 93 cặp material
chưa hỗ trợ và các nhóm dữ liệu chưa port. Không tính chúng là đã hoàn thành.

## Bản chuẩn bị vật liệu cho đạo cụ GLB

`tools/build_octopath_gameplay_materials.gd` kế thừa builder có sẵn, dựng bốn
wrapper của GLB đạo cụ hiện tại, đối chiếu material theo manifest normal và
chỉ thêm normal texture/scale vào bản sao material. Giữ albedo/mesh/UV/transform
GLB, không đổi file nguồn. Chỉ xuất vào thư mục proposal mới:
`godot --headless --path . --script tools/build_octopath_gameplay_materials.gd -- res://art_source/proposals/NEW_NAME`.

Người dùng đã chỉ thị **chưa đưa vào game**. Các thay đổi scene chợ và player
được gỡ trước khi commit; file chuẩn bị giữ trong proposal, không tích hợp
vào runtime của màn chơi. Đã kiểm tra build/lưu/tải lại bốn wrapper. Không chạy
bộ test tự động. Thư viện chuyển đổi trước đó giữ nguyên.

## Mở rộng họ FX đơn giản, chỉ cập nhật thư viện

Bộ fx_library hiện có 48 biến thể/36 material trên 15 mesh, còn 23 mesh chưa
có bản thích ứng và 82 cặp material chưa hỗ trợ. Thêm các họ BaseTexture đơn
và BaseTexture/Opacity không distortion/refraction; chấp nhận translucent và
additive, chỉ khi OpacityTexture_Switch được xác định tường minh.
Không bỏ qua một switch thiếu bằng cách đoán giá trị mặc định.
Shader use_opacity_texture mặc định true giữ cấu hình cũ; false bỏ mask riêng.
Additive dùng shader sinh từ cùng template với render_mode đổi thành blend_add.

Theo chỉ thị mới, chưa tích hợp vào màn chơi. Các thay đổi thử nghiệm vào
scene chợ/player đã gỡ, không commit. Thư viện runtime sẵn sàng để chọn dùng
không đồng nghĩa asset đã được đặt vào game.

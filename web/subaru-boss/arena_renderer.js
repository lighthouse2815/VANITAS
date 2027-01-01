import {
  ARENA,
  PLAYER_CFG,
  SUBARU_COLS,
  SUBARU_FRAME_H,
  SUBARU_FRAME_W,
  SUBARU_ORIGIN_X,
  SUBARU_ORIGIN_Y,
  SUBARU_CFG,
} from "./subaru_data.js";

// Deterministic hash để vẽ hoa văn phiến đá & tro cổ kính giống nhau qua các lần resize
function hash2(n) {
  const x = Math.sin(n * 127.1 + 311.7) * 43758.5453123;
  return x - Math.floor(x);
}

// Pre-render nền Đền Tro HD-2D + cache vignette + tái sử dụng tint canvas để giữ 60/120 FPS cứng đơ.
export class ArenaRenderer {
  constructor(canvas, assets) {
    this.canvas = canvas;
    this.ctx = canvas.getContext("2d", { alpha: false });
    this.assets = assets;
    this.width = 1280;
    this.height = 720;
    this.dpr = 1;
    this.scale = 42;

    this.backdrop = document.createElement("canvas");
    this.backdropCtx = this.backdrop.getContext("2d", { alpha: false });
    this.backdropOriginX = 0;
    this.backdropOriginY = 0;

    // Cache vignette 1 lần khi resize (tránh tính radialGradient full-screen mỗi frame)
    this.vignette = document.createElement("canvas");
    this.vignetteCtx = this.vignette.getContext("2d");

    // Tint canvas tái sử dụng 1 cái cho hit flash & tàn ảnh (không dùng ctx.filter)
    this.tintCanvas = document.createElement("canvas");
    this.tintCanvas.width = 320;
    this.tintCanvas.height = 240;
    this.tintCtx = this.tintCanvas.getContext("2d");

    this._drawList = [];
    this._origin = { x: 0, y: 0 };

    // Hạt tro & bụi vàng bay lơ lửng
    this.embers = Array.from({ length: 56 }, (_, i) => ({
      x: (hash2(i * 3.1) * 2 - 1) * 11.8,
      z: (hash2(i * 7.3) * 2 - 1) * 10.6,
      y: hash2(i * 5.7) * 4.4,
      s: 0.55 + hash2(i * 11.1) * 1.4,
      sp: 0.22 + hash2(i * 13.7) * 0.55,
      ph: i * 1.13,
      gold: i % 3 === 0,
    }));

    this.resize();
  }

  resize() {
    this.dpr = Math.min(window.devicePixelRatio || 1, 2);
    this.width = Math.max(320, window.innerWidth);
    this.height = Math.max(240, window.innerHeight);
    this.canvas.width = Math.round(this.width * this.dpr);
    this.canvas.height = Math.round(this.height * this.dpr);
    this.ctx.setTransform(this.dpr, 0, 0, this.dpr, 0, 0);

    const fitW = this.width / (ARENA.worldHalfW * 2);
    const fitH = this.height / (ARENA.radius * 2 * ARENA.tilt + 6.4);
    this.scale = Math.max(19, Math.min(54, Math.min(fitW, fitH) * 1.04));

    this._buildBackdrop();
    this._buildVignette();
  }

  worldToScreen(wx, wz, camX, camZ, out = this._origin) {
    out.x = this.width * 0.5 + (wx - camX) * this.scale;
    out.y = this.height * 0.55 + (wz - camZ) * this.scale * ARENA.tilt;
    return out;
  }

  screenToWorld(sx, sy, camX, camZ) {
    return {
      x: camX + (sx - this.width * 0.5) / this.scale,
      z: camZ + (sy - this.height * 0.55) / (this.scale * ARENA.tilt),
    };
  }

  _buildVignette() {
    this.vignette.width = this.width;
    this.vignette.height = this.height;
    const vc = this.vignetteCtx;
    vc.clearRect(0, 0, this.width, this.height);
    const r = Math.hypot(this.width, this.height) * 0.62;
    const g = vc.createRadialGradient(this.width * 0.5, this.height * 0.48, r * 0.42, this.width * 0.5, this.height * 0.5, r);
    g.addColorStop(0, "rgba(0, 0, 0, 0)");
    g.addColorStop(0.72, "rgba(6, 5, 11, 0.28)");
    g.addColorStop(1, "rgba(4, 3, 8, 0.68)");
    vc.fillStyle = g;
    vc.fillRect(0, 0, this.width, this.height);
  }

  _drawArchWindow(c, wx, wy, ww, wh, isMain = false) {
    const grad = c.createLinearGradient(wx, wy - wh * 0.72, wx, wy + wh * 0.42);
    if (isMain) {
      grad.addColorStop(0, "#9f6ff0");
      grad.addColorStop(0.32, "#4d56ba");
      grad.addColorStop(0.68, "#e38c4e");
      grad.addColorStop(1, "#331e2c");
    } else {
      grad.addColorStop(0, "#5c459e");
      grad.addColorStop(0.5, "#2f397a");
      grad.addColorStop(1, "#251a2e");
    }
    c.save();
    c.fillStyle = grad;
    c.beginPath();
    c.moveTo(wx - ww * 0.5, wy + wh * 0.36);
    c.lineTo(wx - ww * 0.5, wy - wh * 0.14);
    c.quadraticCurveTo(wx, wy - wh * 0.96, wx + ww * 0.5, wy - wh * 0.14);
    c.lineTo(wx + ww * 0.5, wy + wh * 0.36);
    c.closePath();
    c.fill();

    // Hoa hồng kính màu phía trên cửa chính
    if (isMain) {
      const ry = wy - wh * 0.2;
      const rr = ww * 0.3;
      c.fillStyle = "rgba(255, 224, 168, 0.5)";
      c.beginPath();
      c.arc(wx, ry, rr * 0.48, 0, Math.PI * 2);
      c.fill();
      c.strokeStyle = "#12141e";
      c.lineWidth = Math.max(1.5, ww * 0.045);
      c.beginPath();
      c.arc(wx, ry, rr, 0, Math.PI * 2);
      c.stroke();
      for (let i = 0; i < 8; i++) {
        const a = (i / 8) * Math.PI * 2;
        c.beginPath();
        c.moveTo(wx, ry);
        c.lineTo(wx + Math.cos(a) * rr, ry + Math.sin(a) * rr);
        c.stroke();
      }
    }

    // Khung nan đá Gothic
    c.strokeStyle = "#12141d";
    c.lineWidth = Math.max(2, ww * 0.055);
    c.beginPath();
    c.moveTo(wx - ww * 0.5, wy + wh * 0.36);
    c.lineTo(wx - ww * 0.5, wy - wh * 0.14);
    c.quadraticCurveTo(wx, wy - wh * 0.96, wx + ww * 0.5, wy - wh * 0.14);
    c.lineTo(wx + ww * 0.5, wy + wh * 0.36);
    c.closePath();
    c.stroke();
    c.lineWidth = Math.max(1.2, ww * 0.03);
    c.beginPath();
    c.moveTo(wx, wy - wh * 0.5);
    c.lineTo(wx, wy + wh * 0.36);
    c.moveTo(wx - ww * 0.5, wy + wh * 0.06);
    c.lineTo(wx + ww * 0.5, wy + wh * 0.06);
    c.stroke();

    // Hào quang dịu hắt ra quanh cửa
    c.globalCompositeOperation = "lighter";
    const aura = c.createRadialGradient(wx, wy - wh * 0.05, ww * 0.1, wx, wy, ww * (isMain ? 1.7 : 1.25));
    aura.addColorStop(0, isMain ? "rgba(182, 130, 255, 0.24)" : "rgba(116, 98, 212, 0.14)");
    aura.addColorStop(0.5, isMain ? "rgba(232, 146, 82, 0.1)" : "rgba(62, 68, 148, 0.05)");
    aura.addColorStop(1, "rgba(0, 0, 0, 0)");
    c.fillStyle = aura;
    c.beginPath();
    c.arc(wx, wy, ww * (isMain ? 1.7 : 1.25), 0, Math.PI * 2);
    c.fill();
    c.restore();
  }

  _buildBackdrop() {
    const s = this.scale;
    const padX = Math.ceil(ARENA.radius * s + 360);
    const padY = Math.ceil(ARENA.radius * s * ARENA.tilt + 340);
    const bw = padX * 2;
    const bh = padY * 2;
    this.backdrop.width = bw;
    this.backdrop.height = bh;
    this.backdropOriginX = padX;
    this.backdropOriginY = padY;

    const c = this.backdropCtx;
    c.fillStyle = "#06070c";
    c.fillRect(0, 0, bw, bh);

    // Không gian vòm thánh đường phía sau
    const bgGlow = c.createRadialGradient(padX, padY - 11.5 * s * ARENA.tilt, s * 0.8, padX, padY, ARENA.radius * s * 1.75);
    bgGlow.addColorStop(0, "rgba(84, 52, 136, 0.44)");
    bgGlow.addColorStop(0.45, "rgba(22, 26, 44, 0.36)");
    bgGlow.addColorStop(1, "rgba(6, 7, 12, 0)");
    c.fillStyle = bgGlow;
    c.fillRect(0, 0, bw, bh);

    // Tường vòm đá bán nguyệt phía bắc
    const wallY = padY - ARENA.radius * s * ARENA.tilt;
    const wallGrad = c.createLinearGradient(padX, wallY - 6.2 * s, padX, wallY + 0.6 * s);
    wallGrad.addColorStop(0, "#0b0d15");
    wallGrad.addColorStop(0.55, "#171b29");
    wallGrad.addColorStop(1, "#1e2234");
    c.fillStyle = wallGrad;
    c.beginPath();
    c.ellipse(padX, padY, (ARENA.radius + 1.25) * s, (ARENA.radius + 1.25) * s * ARENA.tilt, 0, Math.PI, Math.PI * 2);
    c.lineTo(padX + (ARENA.radius + 1.25) * s, wallY - 6.2 * s);
    c.lineTo(padX - (ARENA.radius + 1.25) * s, wallY - 6.2 * s);
    c.closePath();
    c.fill();

    // Đường ron đá trên tường hậu cảnh
    c.strokeStyle = "rgba(8, 9, 14, 0.48)";
    c.lineWidth = Math.max(1, s * 0.03);
    for (let row = 0; row < 7; row++) {
      const yy = wallY - row * 0.88 * s;
      c.beginPath();
      c.moveTo(padX - (ARENA.radius + 1.1) * s, yy);
      c.lineTo(padX + (ARENA.radius + 1.1) * s, yy);
      c.stroke();
    }

    // 3 cửa kính màu Gothic (1 chính giữa lớn + 2 cửa phụ hai bên)
    this._drawArchWindow(c, padX - 5.2 * s, wallY - 1.45 * s, 1.8 * s, 3.1 * s, false);
    this._drawArchWindow(c, padX + 5.2 * s, wallY - 1.45 * s, 1.8 * s, 3.1 * s, false);
    this._drawArchWindow(c, padX, wallY - 2.0 * s, 3.5 * s, 4.15 * s, true);

    // Hai trụ tượng hiền giả nhỏ phía hai bên đài lửa
    for (const side of [-1, 1]) {
      const tx = padX + side * 2.55 * s;
      const ty = wallY + 0.8 * s;
      c.fillStyle = "#2b2f40";
      c.fillRect(tx - 0.36 * s, ty - 1.85 * s, 0.72 * s, 1.85 * s);
      c.fillStyle = "#484d64";
      c.beginPath();
      c.arc(tx, ty - 2.08 * s, 0.25 * s, 0, Math.PI * 2);
      c.fill();
    }

    // Mép đá dầy quanh bệ sàn tròn
    const rx = (ARENA.radius + 0.78) * s;
    const rz = (ARENA.radius + 0.78) * s * ARENA.tilt;
    const rimGrad = c.createLinearGradient(padX, padY - rz, padX, padY + rz + 0.65 * s);
    rimGrad.addColorStop(0, "#232838");
    rimGrad.addColorStop(0.65, "#151924");
    rimGrad.addColorStop(1, "#0b0d14");
    c.fillStyle = rimGrad;
    c.beginPath();
    c.ellipse(padX, padY + s * 0.45, rx, rz, 0, 0, Math.PI * 2);
    c.fill();

    // Sàn tròn chính Đền Tro
    const floorRx = ARENA.radius * s;
    const floorRz = ARENA.radius * s * ARENA.tilt;
    c.save();
    c.beginPath();
    c.ellipse(padX, padY, floorRx, floorRz, 0, 0, Math.PI * 2);
    c.clip();

    const floorGrad = c.createRadialGradient(padX, padY - s * 1.6, s * 0.6, padX, padY, floorRx);
    floorGrad.addColorStop(0, "#373d52");
    floorGrad.addColorStop(0.5, "#252b3b");
    floorGrad.addColorStop(0.86, "#191d29");
    floorGrad.addColorStop(1, "#12151f");
    c.fillStyle = floorGrad;
    c.fillRect(padX - floorRx, padY - floorRz, floorRx * 2, floorRz * 2);

    // Chấm hạt đá / tro phủ tự nhiên (vẽ 1 lần duy nhất lúc resize!)
    for (let i = 0; i < 420; i++) {
      const a = hash2(i * 4.7) * Math.PI * 2;
      const dist = Math.sqrt(hash2(i * 9.3)) * (ARENA.radius - 0.3);
      const px = padX + Math.cos(a) * dist * s;
      const py = padY + Math.sin(a) * dist * s * ARENA.tilt;
      const sz = (0.08 + hash2(i * 2.3) * 0.24) * s;
      c.fillStyle = i % 2 === 0 ? "rgba(255, 240, 214, 0.04)" : "rgba(4, 5, 9, 0.16)";
      c.fillRect(px, py, sz, sz * 0.65);
    }

    // Gạch phiến đồng tâm & nan tỏa
    c.strokeStyle = "rgba(8, 9, 15, 0.48)";
    c.lineWidth = Math.max(1, s * 0.036);
    for (let ring = 2.6; ring < ARENA.radius; ring += 2.35) {
      c.beginPath();
      c.ellipse(padX, padY, ring * s, ring * s * ARENA.tilt, 0, 0, Math.PI * 2);
      c.stroke();
    }
    const spokes = 16;
    for (let i = 0; i < spokes; i++) {
      const a = (i / spokes) * Math.PI * 2;
      c.beginPath();
      c.moveTo(padX + Math.cos(a) * 2.6 * s, padY + Math.sin(a) * 2.6 * s * ARENA.tilt);
      c.lineTo(padX + Math.cos(a) * floorRx, padY + Math.sin(a) * floorRz);
      c.stroke();
    }

    // Vết nứt đá mảnh tạo chiều sâu cổ đại
    c.strokeStyle = "rgba(6, 7, 12, 0.52)";
    c.lineWidth = Math.max(1, s * 0.025);
    for (let i = 0; i < 14; i++) {
      const a = hash2(i * 19.1) * Math.PI * 2;
      const r0 = (2.8 + hash2(i * 15.3) * 6.8) * s;
      let cx = padX + Math.cos(a) * r0;
      let cy = padY + Math.sin(a) * r0 * ARENA.tilt;
      c.beginPath();
      c.moveTo(cx, cy);
      for (let k = 0; k < 4; k++) {
        cx += (hash2(i * 23 + k * 7) - 0.5) * 1.15 * s;
        cy += (hash2(i * 29 + k * 5) - 0.5) * 0.72 * s;
        c.lineTo(cx, cy);
      }
      c.stroke();
    }

    // Thảm dẫn màu đỏ rượu vang sờn rách lên đài lửa
    const rugW = 2.6 * s;
    const rugGrad = c.createLinearGradient(padX - rugW * 0.5, padY, padX + rugW * 0.5, padY);
    rugGrad.addColorStop(0, "rgba(74, 22, 34, 0.36)");
    rugGrad.addColorStop(0.5, "rgba(104, 28, 42, 0.44)");
    rugGrad.addColorStop(1, "rgba(74, 22, 34, 0.36)");
    c.fillStyle = rugGrad;
    c.fillRect(padX - rugW * 0.5, padY - floorRz, rugW, floorRz * 2);
    c.strokeStyle = "rgba(222, 186, 122, 0.28)";
    c.lineWidth = Math.max(1, s * 0.045);
    c.beginPath();
    c.moveTo(padX - rugW * 0.44, padY - floorRz);
    c.lineTo(padX - rugW * 0.44, padY + floorRz);
    c.moveTo(padX + rugW * 0.44, padY - floorRz);
    c.lineTo(padX + rugW * 0.44, padY + floorRz);
    c.stroke();

    // Cổ ngữ ngôi sao 8 cánh trung tâm
    c.strokeStyle = "rgba(224, 192, 134, 0.24)";
    c.lineWidth = Math.max(1.5, s * 0.065);
    c.beginPath();
    c.ellipse(padX, padY, 3.25 * s, 3.25 * s * ARENA.tilt, 0, 0, Math.PI * 2);
    c.stroke();
    c.strokeStyle = "rgba(168, 120, 240, 0.28)";
    c.lineWidth = Math.max(1, s * 0.04);
    c.beginPath();
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2;
      c.moveTo(padX + Math.cos(a) * 3.1 * s, padY + Math.sin(a) * 3.1 * s * ARENA.tilt);
      c.lineTo(padX + Math.cos(a + (Math.PI * 3) / 4) * 3.1 * s, padY + Math.sin(a + (Math.PI * 3) / 4) * 3.1 * s * ARENA.tilt);
    }
    c.stroke();

    // Bóng đổ dài của 4 trụ đá
    c.fillStyle = "rgba(4, 5, 10, 0.36)";
    for (let i = 0; i < ARENA.pillars.length; i++) {
      const pl = ARENA.pillars[i];
      const px = padX + pl.x * s;
      const py = padY + pl.z * s * ARENA.tilt;
      c.beginPath();
      c.ellipse(px, py + 0.55 * s, pl.r * 1.15 * s, pl.r * 0.8 * s, 0, 0, Math.PI * 2);
      c.fill();
    }

    // Luồng sáng màu từ 3 cửa kính đổ dài xuống mặt sàn
    const shaftMain = c.createLinearGradient(padX, padY - floorRz, padX, padY + 3.2 * s * ARENA.tilt);
    shaftMain.addColorStop(0, "rgba(176, 132, 255, 0.34)");
    shaftMain.addColorStop(0.45, "rgba(236, 160, 88, 0.16)");
    shaftMain.addColorStop(1, "rgba(236, 160, 88, 0)");
    c.fillStyle = shaftMain;
    c.beginPath();
    c.moveTo(padX - 2.3 * s, padY - floorRz);
    c.lineTo(padX + 2.3 * s, padY - floorRz);
    c.lineTo(padX + 5.4 * s, padY + 3.2 * s * ARENA.tilt);
    c.lineTo(padX - 5.4 * s, padY + 3.2 * s * ARENA.tilt);
    c.closePath();
    c.fill();

    for (const side of [-1, 1]) {
      const sx = padX + side * 5.2 * s;
      const sh = c.createLinearGradient(sx, padY - floorRz, sx, padY + 0.4 * s * ARENA.tilt);
      sh.addColorStop(0, "rgba(104, 114, 232, 0.16)");
      sh.addColorStop(1, "rgba(104, 114, 232, 0)");
      c.fillStyle = sh;
      c.beginPath();
      c.moveTo(sx - 1.1 * s, padY - floorRz);
      c.lineTo(sx + 1.1 * s, padY - floorRz);
      c.lineTo(sx + 2.4 * s, padY + 0.4 * s * ARENA.tilt);
      c.lineTo(sx - 2.4 * s, padY + 0.4 * s * ARENA.tilt);
      c.closePath();
      c.fill();
    }
    c.restore();

    // Viền đá sáng mặt trên mép đấu trường
    c.strokeStyle = "#565e78";
    c.lineWidth = Math.max(2, s * 0.12);
    c.beginPath();
    c.ellipse(padX, padY, floorRx, floorRz, 0, 0, Math.PI * 2);
    c.stroke();
    c.strokeStyle = "rgba(255, 226, 178, 0.16)";
    c.lineWidth = Math.max(1, s * 0.04);
    c.beginPath();
    c.ellipse(padX, padY, floorRx - s * 0.12, floorRz - s * 0.09, 0, 0, Math.PI * 2);
    c.stroke();
  }

  _drawTinted(img, sx, sy, sw, sh, dx, dy, dw, dh, color, alpha = 1, flipH = false) {
    const tc = this.tintCanvas;
    const tw = Math.max(1, Math.ceil(sw));
    const th = Math.max(1, Math.ceil(sh));
    if (tc.width < tw || tc.height < th) {
      tc.width = Math.max(tc.width, tw);
      tc.height = Math.max(tc.height, th);
    }
    const tctx = this.tintCtx;
    tctx.globalCompositeOperation = "source-over";
    tctx.clearRect(0, 0, tw, th);
    tctx.imageSmoothingEnabled = false;
    tctx.drawImage(img, sx, sy, sw, sh, 0, 0, tw, th);
    tctx.globalCompositeOperation = "source-atop";
    tctx.fillStyle = color;
    tctx.fillRect(0, 0, tw, th);
    tctx.globalCompositeOperation = "source-over";

    const ctx = this.ctx;
    ctx.save();
    ctx.globalAlpha = alpha;
    ctx.imageSmoothingEnabled = false;
    if (flipH) {
      ctx.translate(dx + dw, dy);
      ctx.scale(-1, 1);
      ctx.drawImage(tc, 0, 0, tw, th, 0, 0, dw, dh);
    } else {
      ctx.drawImage(tc, 0, 0, tw, th, dx, dy, dw, dh);
    }
    ctx.restore();
  }

  render(state, interp) {
    const ctx = this.ctx;
    const s = this.scale;
    const now = state.time;

    const camX = state.cam.prevX + (state.cam.x - state.cam.prevX) * interp + state.shakeX;
    const camZ = state.cam.prevZ + (state.cam.z - state.cam.prevZ) * interp + state.shakeZ;
    const pX = state.player.prevX + (state.player.x - state.player.prevX) * interp;
    const pZ = state.player.prevZ + (state.player.z - state.player.prevZ) * interp;
    const bX = state.boss.prevX + (state.boss.x - state.boss.prevX) * interp;
    const bZ = state.boss.prevZ + (state.boss.z - state.boss.prevZ) * interp;

    // 1. Blit backdrop Đền Tro tĩnh
    ctx.fillStyle = "#06070c";
    ctx.fillRect(0, 0, this.width, this.height);
    const bx = Math.round(this.width * 0.5 - camX * s - this.backdropOriginX);
    const by = Math.round(this.height * 0.55 - camZ * s * ARENA.tilt - this.backdropOriginY);
    ctx.drawImage(this.backdrop, bx, by);

    // 2. Sương mù tím nhẹ trôi chậm phía sau tường
    const fogShift = Math.sin(now * 0.25) * 0.8 * s;
    const fogG = ctx.createRadialGradient(this.width * 0.5 + fogShift, this.height * 0.2, s, this.width * 0.5, this.height * 0.28, this.width * 0.55);
    fogG.addColorStop(0, "rgba(138, 104, 214, 0.08)");
    fogG.addColorStop(1, "rgba(138, 104, 214, 0)");
    ctx.fillStyle = fogG;
    ctx.fillRect(0, 0, this.width, this.height * 0.6);

    const origin = this._origin;

    // 3. Ánh lửa ấm động trên sàn từ 4 chậu lửa
    const flicker = 0.92 + Math.sin(now * 9.3) * 0.05 + Math.cos(now * 14.7) * 0.03;
    ctx.save();
    ctx.globalCompositeOperation = "lighter";
    for (let i = 0; i < ARENA.braziers.length; i++) {
      const bz = ARENA.braziers[i];
      this.worldToScreen(bz.x, bz.z, camX, camZ, origin);
      const r = 4.5 * s * flicker;
      const g = ctx.createRadialGradient(origin.x, origin.y, 0, origin.x, origin.y, r);
      g.addColorStop(0, "rgba(255, 152, 62, 0.25)");
      g.addColorStop(0.45, "rgba(255, 96, 30, 0.09)");
      g.addColorStop(1, "rgba(255, 96, 30, 0)");
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.ellipse(origin.x, origin.y, r, r * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();

    // 4. Vệt báo đòn + vòng chỉ hướng + sóng xung kích mặt sàn
    this._drawPlayerGuide(state, pX, pZ, camX, camZ);
    this._drawGroundTelegraphs(state, bX, bZ, pX, pZ, camX, camZ);
    this._drawShockwaves(state, camX, camZ);

    // 5. Vệt chém người chơi
    if (state.player.slashFX > 0) this._drawPlayerSlash(state, pX, pZ, camX, camZ);

    // 6. Bóng dưới chân
    ctx.fillStyle = "rgba(0, 0, 0, 0.44)";
    this.worldToScreen(pX, pZ, camX, camZ, origin);
    ctx.beginPath();
    ctx.ellipse(origin.x, origin.y, 0.5 * s, 0.23 * s, 0, 0, Math.PI * 2);
    ctx.fill();
    if (state.boss.state !== "dead" || state.boss.deathTime < 1.2) {
      this.worldToScreen(bX, bZ, camX, camZ, origin);
      ctx.beginPath();
      ctx.ellipse(origin.x, origin.y, 0.58 * s, 0.26 * s, 0, 0, Math.PI * 2);
      ctx.fill();
    }

    // 7. Tàn ảnh (lăn né / Nguyệt trảm / Despair)
    this._drawAfterimages(state, camX, camZ);

    // 8. Sắp xếp chiều sâu y-sort
    const list = this._drawList;
    list.length = 0;
    list.push({ type: "altar", z: ARENA.altar.z });
    for (let i = 0; i < ARENA.pillars.length; i++) list.push({ type: "pillar", z: ARENA.pillars[i].z, i });
    for (let i = 0; i < ARENA.braziers.length; i++) list.push({ type: "brazier", z: ARENA.braziers[i].z, i });
    list.push({ type: "player", z: pZ });
    list.push({ type: "boss", z: bZ });
    if (state.boss.gripFX > 0) list.push({ type: "grip", z: state.boss.gripZ + 0.05 });
    if (state.boss.minyaActive || state.boss.castingMinya) list.push({ type: "minya", z: state.boss.minyaActive ? state.boss.minyaZ : bZ + 0.1 });
    list.sort((a, b) => a.z - b.z);

    for (let i = 0; i < list.length; i++) {
      const item = list[i];
      if (item.type === "altar") this._drawAltar(state, camX, camZ);
      else if (item.type === "pillar") this._drawPillar(ARENA.pillars[item.i], camX, camZ);
      else if (item.type === "brazier") this._drawBrazier(ARENA.braziers[item.i], now + item.i * 1.4, camX, camZ);
      else if (item.type === "player") this._drawPlayer(state, pX, pZ, camX, camZ);
      else if (item.type === "boss") this._drawBoss(state, bX, bZ, camX, camZ);
      else if (item.type === "grip") this._drawGrip(state, camX, camZ);
      else if (item.type === "minya") this._drawMinya(state, bX, bZ, camX, camZ);
    }

    // 9. Invisible Providence hands
    if (state.boss.castingProvidence && state.boss.state === "attack") {
      this._drawProvidenceHands(state, bX, bZ, camX, camZ);
    }

    // 10. Nhãn trạng thái đầu Subaru
    if (state.boss.state !== "dead") this._drawBossLabel(state, bX, bZ, camX, camZ);

    // 11. Hạt & popups
    this._drawParticles(state, camX, camZ);
    this._drawPopups(state, camX, camZ);

    // 12. Vignette nhẹ (blit 1 drawImage)
    ctx.drawImage(this.vignette, 0, 0);

    // 13. Màn mù Shamak
    if (state.player.shamakLeft > 0) {
      this.worldToScreen(pX, pZ, camX, camZ, origin);
      const intensity = Math.min(1, Math.min(SUBARU_CFG.shamakDuration - state.player.shamakLeft, state.player.shamakLeft) * 4);
      const inner = Math.max(40, s * 2.1);
      const outer = Math.max(160, s * 6.8);
      const sg = ctx.createRadialGradient(origin.x, origin.y - s * 0.8, inner, origin.x, origin.y - s * 0.8, outer);
      sg.addColorStop(0, `rgba(18, 8, 30, ${0.08 * intensity})`);
      sg.addColorStop(0.55, `rgba(12, 6, 22, ${0.78 * intensity})`);
      sg.addColorStop(1, `rgba(6, 3, 12, ${0.95 * intensity})`);
      ctx.fillStyle = sg;
      ctx.fillRect(0, 0, this.width, this.height);
    }

    // 14. Return by Death tua ngược
    if (state.rewind.active && state.rewind.currentCanvas) {
      ctx.save();
      ctx.globalAlpha = 0.94;
      ctx.drawImage(state.rewind.currentCanvas, 0, 0, this.width, this.height);
      ctx.globalCompositeOperation = "color";
      ctx.fillStyle = "rgba(150, 118, 220, 0.56)";
      ctx.fillRect(0, 0, this.width, this.height);
      ctx.restore();
      ctx.fillStyle = "rgba(255, 255, 255, 0.06)";
      ctx.fillRect(0, (now * 560) % this.height, this.width, 6);
    }
  }

  _drawPlayerGuide(state, pX, pZ, camX, camZ) {
    if (!state.started || state.player.isDead) return;
    const ctx = this.ctx;
    const s = this.scale;
    const p = state.player;
    const orig = this.worldToScreen(pX, pZ, camX, camZ, { x: 0, y: 0 });
    let ax = p.aimX;
    let az = p.aimZ;
    if (p.shamakLeft > 0) {
      const ang = ((35 * Math.PI) / 180) * Math.sin(p.shamakLeft * 8);
      const cc = Math.cos(ang);
      const ss = Math.sin(ang);
      [ax, az] = [ax * cc - az * ss, ax * ss + az * cc];
    }
    const baseA = Math.atan2(az, ax);
    ctx.save();
    ctx.translate(orig.x, orig.y);
    ctx.scale(1, ARENA.tilt);
    ctx.strokeStyle = p.shamakLeft > 0
      ? "rgba(202, 134, 255, 0.65)"
      : p.counterLeft > 0
      ? "rgba(255, 198, 92, 0.72)"
      : "rgba(245, 214, 146, 0.28)";
    ctx.lineWidth = p.counterLeft > 0 ? 3 : 2;
    ctx.beginPath();
    ctx.arc(0, 0, 0.92 * s, baseA - 0.55, baseA + 0.55);
    ctx.stroke();
    ctx.restore();
  }

  _drawShockwaves(state, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this._origin;
    for (let i = 0; i < state.shockwaves.length; i++) {
      const sw = state.shockwaves[i];
      if (sw.life <= 0) continue;
      const t = 1 - sw.life / sw.maxLife;
      const r = (sw.startR + (sw.endR - sw.startR) * (1 - (1 - t) * (1 - t))) * s;
      this.worldToScreen(sw.x, sw.z, camX, camZ, orig);
      ctx.save();
      ctx.globalAlpha = Math.max(0, 1 - t);
      ctx.strokeStyle = sw.color;
      ctx.lineWidth = Math.max(1.5, sw.width * s * (1 - t * 0.7));
      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, r, r * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.stroke();
      ctx.restore();
    }
  }

  _drawAfterimages(state, camX, camZ) {
    const s = this.scale;
    const orig = this._origin;
    for (let i = 0; i < state.afterimages.length; i++) {
      const af = state.afterimages[i];
      if (af.life <= 0) continue;
      const alpha = (af.life / af.maxLife) * 0.44;
      this.worldToScreen(af.x, af.z, camX, camZ, orig);
      if (af.kind === "boss") {
        const col = af.fi % SUBARU_COLS;
        const row = Math.floor(af.fi / SUBARU_COLS);
        const ds = 0.034 * s;
        this._drawTinted(
          this.assets.subaruImg,
          col * SUBARU_FRAME_W,
          row * SUBARU_FRAME_H,
          SUBARU_FRAME_W,
          SUBARU_FRAME_H,
          Math.round(orig.x - SUBARU_ORIGIN_X * ds),
          Math.round(orig.y - SUBARU_ORIGIN_Y * ds),
          Math.round(SUBARU_FRAME_W * ds),
          Math.round(SUBARU_FRAME_H * ds),
          af.color,
          alpha,
          af.flipH
        );
      } else {
        const [fx, fy, fw, fh, ox, oy] = af.frame;
        const ds = 0.0152 * s;
        this._drawTinted(
          this.assets.roninAtlas,
          fx,
          fy,
          fw,
          fh,
          Math.round(orig.x + ox * ds),
          Math.round(orig.y + oy * ds),
          Math.round(fw * ds),
          Math.round(fh * ds),
          af.color,
          alpha,
          false
        );
      }
    }
  }

  _drawGroundTelegraphs(state, bX, bZ, pX, pZ, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const boss = state.boss;
    const orig = this._origin;

    if (boss.castingProvidence) {
      const progress = boss.state === "windup" ? 1 - boss.stateTimer / SUBARU_CFG.providenceWindup : 1;
      for (let i = 0; i < boss.providenceAngles.length; i++) {
        const ang = boss.providenceAngles[i];
        const dx = Math.cos(ang);
        const dz = Math.sin(ang);
        const p0 = this.worldToScreen(bX, bZ, camX, camZ, { x: 0, y: 0 });
        const p1 = this.worldToScreen(bX + dx * SUBARU_CFG.providenceLength, bZ + dz * SUBARU_CFG.providenceLength, camX, camZ, { x: 0, y: 0 });
        const ux = p1.x - p0.x;
        const uy = p1.y - p0.y;
        const len = Math.hypot(ux, uy) || 1;
        const nx = (-uy / len) * SUBARU_CFG.providenceHalfWidth * s;
        const ny = (ux / len) * SUBARU_CFG.providenceHalfWidth * s;

        ctx.save();
        ctx.beginPath();
        ctx.moveTo(p0.x + nx, p0.y + ny);
        ctx.lineTo(p1.x + nx, p1.y + ny);
        ctx.lineTo(p1.x - nx, p1.y - ny);
        ctx.lineTo(p0.x - nx, p0.y - ny);
        ctx.closePath();
        ctx.fillStyle = boss.state === "attack" ? "rgba(180, 70, 255, 0.36)" : `rgba(190, 62, 118, ${0.16 + progress * 0.24})`;
        ctx.fill();
        ctx.strokeStyle = boss.state === "attack" ? "rgba(232, 174, 255, 0.92)" : `rgba(255, 96, 152, ${0.48 + progress * 0.5})`;
        ctx.lineWidth = 2;
        ctx.stroke();

        if (boss.state === "windup") {
          const ex = p0.x + ux * progress;
          const ey = p0.y + uy * progress;
          ctx.beginPath();
          ctx.moveTo(p0.x + nx, p0.y + ny);
          ctx.lineTo(ex + nx, ey + ny);
          ctx.lineTo(ex - nx, ey - ny);
          ctx.lineTo(p0.x - nx, p0.y - ny);
          ctx.closePath();
          ctx.fillStyle = "rgba(220, 90, 170, 0.25)";
          ctx.fill();
        }
        ctx.restore();
      }
    }

    if (boss.state === "windup" && !boss.castingProvidence && !boss.castingMinya && !boss.markActive && !boss.feinting) {
      const dur = boss.riposte ? SUBARU_CFG.riposteWindup : boss.windupDuration;
      const t = Math.max(0, Math.min(1, 1 - boss.stateTimer / dur));
      this.worldToScreen(bX, bZ, camX, camZ, orig);
      ctx.save();
      ctx.translate(orig.x, orig.y);
      ctx.scale(1, ARENA.tilt);
      const a0 = Math.atan2(boss.lockZ, boss.lockX);
      ctx.beginPath();
      ctx.moveTo(0, 0);
      ctx.arc(0, 0, SUBARU_CFG.hitReach * s, a0 - 1.13, a0 + 1.13);
      ctx.closePath();
      ctx.fillStyle = `rgba(255, 110, 62, ${0.14 + t * 0.28})`;
      ctx.fill();
      ctx.strokeStyle = `rgba(255, 194, 108, ${0.45 + t * 0.5})`;
      ctx.lineWidth = 2;
      ctx.stroke();
      ctx.restore();
    }

    if (boss.markActive) {
      const dur = boss.grabbing ? SUBARU_CFG.gripWindup : SUBARU_CFG.despairWindup;
      const prog = Math.max(0, Math.min(1, 1 - boss.stateTimer / dur));
      this.worldToScreen(boss.markX, boss.markZ, camX, camZ, orig);
      const r = (boss.grabbing ? SUBARU_CFG.gripRadius : 0.92) * s;
      ctx.save();
      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, r, r * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.fillStyle = boss.grabbing ? "rgba(130, 56, 210, 0.24)" : "rgba(62, 132, 224, 0.22)";
      ctx.fill();
      ctx.strokeStyle = boss.grabbing ? "#c484ff" : "#80d2ff";
      ctx.lineWidth = 2.5;
      ctx.stroke();

      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, r * prog, r * prog * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.fillStyle = boss.grabbing ? "rgba(182, 102, 255, 0.34)" : "rgba(128, 210, 255, 0.28)";
      ctx.fill();
      ctx.restore();
    }

    if (state.options.showHitbox) {
      ctx.save();
      ctx.lineWidth = 1.5;
      this.worldToScreen(pX, pZ, camX, camZ, orig);
      ctx.strokeStyle = "rgba(104, 240, 152, 0.85)";
      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, PLAYER_CFG.radius * s, PLAYER_CFG.radius * s * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.stroke();

      this.worldToScreen(bX, bZ, camX, camZ, orig);
      ctx.strokeStyle = "rgba(255, 118, 118, 0.85)";
      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, SUBARU_CFG.radius * s, SUBARU_CFG.radius * s * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.stroke();

      const aim = Math.atan2(state.player.aimZ, state.player.aimX);
      this.worldToScreen(pX, pZ, camX, camZ, orig);
      ctx.strokeStyle = "rgba(248, 220, 130, 0.52)";
      ctx.translate(orig.x, orig.y);
      ctx.scale(1, ARENA.tilt);
      ctx.beginPath();
      ctx.moveTo(0, 0);
      ctx.arc(0, 0, PLAYER_CFG.attackReach * s, aim - 1.25, aim + 1.25);
      ctx.closePath();
      ctx.stroke();
      ctx.restore();
    }
  }

  _drawPlayerSlash(state, pX, pZ, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this.worldToScreen(pX, pZ, camX, camZ, { x: 0, y: 0 });
    const p = 1 - state.player.slashFX / state.player.slashFXDur;
    const reach = (state.player.slashSpecial ? PLAYER_CFG.specialReach : PLAYER_CFG.attackReach) * s;
    const baseAng = Math.atan2(state.player.attackZ, state.player.attackX);
    const sweep = state.player.slashSpecial ? 2.7 : 2.15;
    const dir = state.player.combo % 2 === 0 ? -1 : 1;
    const startA = baseAng - sweep * 0.5 * dir;
    const endA = startA + sweep * Math.min(1, p * 1.38) * dir;

    ctx.save();
    ctx.translate(orig.x, orig.y - 0.58 * s);
    ctx.scale(1, ARENA.tilt);
    ctx.globalAlpha = Math.max(0, 1 - p * p);
    // Hào quang ngoài mượt mà
    ctx.strokeStyle = state.player.slashSpecial
      ? "rgba(120, 220, 255, 0.48)"
      : state.player.slashEmpowered
      ? "rgba(255, 146, 56, 0.48)"
      : "rgba(255, 220, 130, 0.4)";
    ctx.lineWidth = (state.player.slashSpecial ? 0.72 : 0.48) * s * (1 - p * 0.5);
    ctx.lineCap = "round";
    ctx.beginPath();
    ctx.arc(0, 0, reach * 0.85, Math.min(startA, endA), Math.max(startA, endA));
    ctx.stroke();
    // Lưỡi chính
    ctx.strokeStyle = state.player.slashSpecial ? "#9de8ff" : state.player.slashEmpowered ? "#ffae47" : "#ffe6a6";
    ctx.lineWidth = (state.player.slashSpecial ? 0.36 : 0.24) * s * (1 - p * 0.55);
    ctx.beginPath();
    ctx.arc(0, 0, reach * 0.87, Math.min(startA, endA), Math.max(startA, endA));
    ctx.stroke();
    // Viền trắng sắc lẹm
    ctx.strokeStyle = "#ffffff";
    ctx.lineWidth = Math.max(2, (state.player.slashSpecial ? 0.14 : 0.09) * s * (1 - p * 0.55));
    ctx.beginPath();
    ctx.arc(0, 0, reach * 0.91, Math.min(startA, endA), Math.max(startA, endA));
    ctx.stroke();
    ctx.restore();
  }

  _drawProvidenceHands(state, bX, bZ, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const img = this.assets.handImg;
    const boss = state.boss;
    const reach = Math.min(1, 0.25 + 2.25 * (1 - boss.stateTimer / SUBARU_CFG.attackDuration));
    const orig = this.worldToScreen(bX, bZ, camX, camZ, { x: 0, y: 0 });

    for (let i = 0; i < boss.providenceAngles.length; i++) {
      const ang = boss.providenceAngles[i];
      const tip = this.worldToScreen(
        bX + Math.cos(ang) * SUBARU_CFG.providenceLength * reach,
        bZ + Math.sin(ang) * SUBARU_CFG.providenceLength * reach,
        camX,
        camZ,
        { x: 0, y: 0 }
      );
      const sx = tip.x - orig.x;
      const sy = tip.y - orig.y;
      const len = Math.hypot(sx, sy);
      if (len < 6) continue;
      ctx.save();
      ctx.translate(orig.x, orig.y - 0.55 * s);
      ctx.rotate(Math.atan2(sy, sx));
      ctx.imageSmoothingEnabled = false;
      ctx.globalAlpha = 0.95;
      ctx.drawImage(img, 0, -0.78 * s, len, 1.56 * s);
      ctx.restore();
    }
  }

  _drawGrip(state, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this.worldToScreen(state.boss.gripX, state.boss.gripZ, camX, camZ, { x: 0, y: 0 });
    const rise = Math.min(1, (0.34 - state.boss.gripFX) / 0.12);
    const h = 1.95 * s * rise;
    ctx.save();
    ctx.translate(orig.x, orig.y);
    ctx.rotate(-Math.PI * 0.5);
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage(this.assets.handImg, 0, -0.72 * s, h, 1.44 * s);
    ctx.restore();
  }

  _drawMinya(state, bX, bZ, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const boss = state.boss;
    const wx = boss.minyaActive ? boss.minyaX : bX;
    const wz = boss.minyaActive ? boss.minyaZ : bZ;
    const wy = boss.minyaActive ? 0.85 : 1.55;
    const orig = this.worldToScreen(wx, wz, camX, camZ, { x: 0, y: 0 });
    const py = orig.y - wy * s;
    const ang = Math.atan2(boss.minyaActive ? boss.minyaVZ : boss.lockZ, boss.minyaActive ? boss.minyaVX : boss.lockX);

    ctx.save();
    ctx.translate(orig.x, py);
    ctx.rotate(ang);
    ctx.fillStyle = "rgba(182, 114, 255, 0.36)";
    ctx.beginPath();
    ctx.ellipse(-0.18 * s, 0, 1.15 * s, 0.44 * s, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#e0c2ff";
    ctx.strokeStyle = "#5c2aa8";
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(0.72 * s, 0);
    ctx.lineTo(-0.08 * s, -0.25 * s);
    ctx.lineTo(-0.62 * s, 0);
    ctx.lineTo(-0.08 * s, 0.25 * s);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
    ctx.restore();
  }

  _drawAltar(state, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this.worldToScreen(ARENA.altar.x, ARENA.altar.z, camX, camZ, { x: 0, y: 0 });
    ctx.save();
    ctx.fillStyle = "#313347";
    ctx.fillRect(orig.x - 1.3 * s, orig.y - 0.6 * s, 2.6 * s, 0.78 * s);
    ctx.fillStyle = "#524c66";
    ctx.fillRect(orig.x - 1.48 * s, orig.y - 0.72 * s, 2.96 * s, 0.18 * s);
    ctx.fillStyle = "#b89b6e";
    ctx.fillRect(orig.x - 0.85 * s, orig.y - 0.56 * s, 1.7 * s, 0.06 * s);

    const pulse = 0.88 + Math.sin(state.time * 7.5) * 0.12;
    const glow = ctx.createRadialGradient(orig.x, orig.y - 1.18 * s, 0, orig.x, orig.y - 1.18 * s, 2.6 * s * pulse);
    glow.addColorStop(0, "rgba(196, 146, 255, 0.56)");
    glow.addColorStop(0.5, "rgba(140, 88, 224, 0.18)");
    glow.addColorStop(1, "rgba(182, 128, 255, 0)");
    ctx.fillStyle = glow;
    ctx.beginPath();
    ctx.arc(orig.x, orig.y - 1.18 * s, 2.6 * s * pulse, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#f2e2ff";
    ctx.beginPath();
    ctx.arc(orig.x, orig.y - 1.15 * s, 0.25 * s * pulse, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  _drawPillar(p, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this.worldToScreen(p.x, p.z, camX, camZ, { x: 0, y: 0 });
    const w = p.r * 1.48 * s;
    const h = 3.85 * s;
    ctx.fillStyle = "#171a26";
    ctx.fillRect(orig.x - w * 0.5, orig.y - h, w, h);
    ctx.fillStyle = "#2c3248";
    ctx.fillRect(orig.x - w * 0.44, orig.y - h, w * 0.34, h);
    ctx.fillStyle = "#3f465f";
    ctx.fillRect(orig.x - w * 0.62, orig.y - 0.34 * s, w * 1.24, 0.36 * s);
    ctx.fillRect(orig.x - w * 0.6, orig.y - h - 0.18 * s, w * 1.2, 0.24 * s);
  }

  _drawBrazier(b, t, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this.worldToScreen(b.x, b.z, camX, camZ, { x: 0, y: 0 });
    ctx.fillStyle = "#1f1d26";
    ctx.fillRect(orig.x - 0.28 * s, orig.y - 0.8 * s, 0.56 * s, 0.8 * s);
    ctx.fillStyle = "#413739";
    ctx.beginPath();
    ctx.ellipse(orig.x, orig.y - 0.82 * s, 0.54 * s, 0.23 * s, 0, 0, Math.PI * 2);
    ctx.fill();
    const fl = Math.sin(t * 11.4) * 0.09 * s;
    const fl2 = Math.cos(t * 15.1) * 0.06 * s;
    ctx.fillStyle = "#ff6d1f";
    ctx.beginPath();
    ctx.moveTo(orig.x - 0.32 * s, orig.y - 0.82 * s);
    ctx.quadraticCurveTo(orig.x - 0.12 * s + fl2, orig.y - 1.62 * s + fl, orig.x, orig.y - 1.74 * s - fl);
    ctx.quadraticCurveTo(orig.x + 0.14 * s - fl2, orig.y - 1.54 * s - fl, orig.x + 0.32 * s, orig.y - 0.82 * s);
    ctx.closePath();
    ctx.fill();
    ctx.fillStyle = "#ffe899";
    ctx.beginPath();
    ctx.arc(orig.x, orig.y - 1.03 * s, 0.18 * s, 0, Math.PI * 2);
    ctx.fill();
  }

  _drawPlayer(state, pX, pZ, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const p = state.player;
    const atlas = this.assets.roninAtlas;
    const meta = this.assets.roninMeta;
    const clip = meta.clips[p.clipName] || meta.clips.idle_s;
    const frameIdx = clip.f[Math.min(p.frameIdx, clip.f.length - 1)];
    const [fx, fy, fw, fh, ox, oy] = meta.frames[frameIdx];

    const drawScale = 0.0152 * s;
    const orig = this.worldToScreen(pX, pZ, camX, camZ, { x: 0, y: 0 });
    const dx = Math.round(orig.x + ox * drawScale);
    const dy = Math.round(orig.y + oy * drawScale - p.lift * s);
    const dw = Math.round(fw * drawScale);
    const dh = Math.round(fh * drawScale);

    ctx.save();
    if (p.invulnTimer > 0 && Math.floor(state.time * 24) % 2 === 0 && !p.isDead) {
      ctx.globalAlpha = 0.72;
    }
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage(atlas, fx, fy, fw, fh, dx, dy, dw, dh);
    ctx.restore();

    if (p.flashTimer > 0) {
      this._drawTinted(atlas, fx, fy, fw, fh, dx, dy, dw, dh, "#ff4a4a", p.flashTimer / 0.18);
    }

    if (p.parryLeft > 0) {
      ctx.save();
      ctx.strokeStyle = "rgba(255, 236, 168, 0.94)";
      ctx.lineWidth = 3.2;
      ctx.beginPath();
      ctx.arc(orig.x, orig.y - 0.85 * s, 0.76 * s, 0, Math.PI * 2);
      ctx.stroke();
      ctx.restore();
    }

    if (p.crystalLeft > 0) {
      ctx.save();
      ctx.fillStyle = "rgba(182, 114, 255, 0.44)";
      ctx.strokeStyle = "#ebd6ff";
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(orig.x, orig.y - 2.15 * s);
      ctx.lineTo(orig.x + 0.72 * s, orig.y - 1.15 * s);
      ctx.lineTo(orig.x + 0.56 * s, orig.y + 0.08 * s);
      ctx.lineTo(orig.x - 0.56 * s, orig.y + 0.08 * s);
      ctx.lineTo(orig.x - 0.72 * s, orig.y - 1.15 * s);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
      ctx.restore();
    }
  }

  _drawBoss(state, bX, bZ, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const b = state.boss;
    const img = this.assets.subaruImg;
    const fi = b.frameGlobal;
    const col = fi % SUBARU_COLS;
    const row = Math.floor(fi / SUBARU_COLS);
    const sx = col * SUBARU_FRAME_W;
    const sy = row * SUBARU_FRAME_H;

    const drawScale = 0.034 * s;
    const orig = this.worldToScreen(bX, bZ, camX, camZ, { x: 0, y: 0 });
    const dw = Math.round(SUBARU_FRAME_W * drawScale);
    const dh = Math.round(SUBARU_FRAME_H * drawScale);
    const dx = Math.round(orig.x - SUBARU_ORIGIN_X * drawScale);
    const dy = Math.round(orig.y - SUBARU_ORIGIN_Y * drawScale);

    ctx.save();
    if (b.enraged && b.state !== "dead") {
      const pulse = 0.92 + Math.sin(state.time * 9.0) * 0.1;
      const g = ctx.createRadialGradient(orig.x, orig.y, 0, orig.x, orig.y, 1.5 * s * pulse);
      g.addColorStop(0, "rgba(186, 76, 255, 0.42)");
      g.addColorStop(1, "rgba(186, 76, 255, 0)");
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, 1.5 * s * pulse, 1.5 * s * ARENA.tilt * pulse, 0, 0, Math.PI * 2);
      ctx.fill();
    }

    ctx.imageSmoothingEnabled = false;
    if (b.flipH) {
      ctx.translate(dx + dw, dy);
      ctx.scale(-1, 1);
      ctx.drawImage(img, sx, sy, SUBARU_FRAME_W, SUBARU_FRAME_H, 0, 0, dw, dh);
    } else {
      ctx.drawImage(img, sx, sy, SUBARU_FRAME_W, SUBARU_FRAME_H, dx, dy, dw, dh);
    }
    ctx.restore();

    if (b.flashTimer > 0) {
      this._drawTinted(img, sx, sy, SUBARU_FRAME_W, SUBARU_FRAME_H, dx, dy, dw, dh, "#ffe09c", b.flashTimer / 0.16, b.flipH);
    }

    if (b.emmLeft > 0) {
      const r = 1.28 * s;
      const cy = orig.y - 1.15 * s;
      ctx.save();
      ctx.fillStyle = "rgba(154, 118, 255, 0.22)";
      ctx.strokeStyle = "#e0cbff";
      ctx.lineWidth = 2.6;
      ctx.beginPath();
      for (let i = 0; i < 6; i++) {
        const a = state.time * 1.4 + (i / 6) * Math.PI * 2;
        const px = orig.x + Math.cos(a) * r;
        const py = cy + Math.sin(a) * r * 1.04;
        if (i === 0) ctx.moveTo(px, py);
        else ctx.lineTo(px, py);
      }
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
      ctx.restore();
    }
  }

  _drawBossLabel(state, bX, bZ, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const b = state.boss;
    const orig = this.worldToScreen(bX, bZ, camX, camZ, { x: 0, y: 0 });
    const y = orig.y - 2.65 * s;

    let top = b.enraged ? "Subaru · Cuồng nộ" : "Subaru";
    if (state.options.showBossHp) top += ` · ${b.hp}/${b.maxHp}`;
    let sub = "";
    let color = "#f2dec0";
    if (b.markActive) {
      sub = b.grabbing ? "Unseen Grip" : "Despair";
      color = b.grabbing ? "#d29eff" : "#80d2ff";
    } else if (b.feinting) {
      sub = "Choáng…";
      color = "#cba1ec";
    } else if (b.riposte) {
      sub = "False Opening!";
      color = "#ff7979";
    } else if (b.castingMinya && b.state === "windup") {
      sub = "Minya";
      color = "#d6aaff";
    } else if (b.castingProvidence && b.state === "windup") {
      sub = "Invisible Providence";
      color = "#ff9ad5";
    } else if (b.state === "windup") {
      sub = "Chuẩn bị đánh!";
      color = "#ffbe5e";
    }
    if (b.emmLeft > 0) top += " · E.M.M";
    else if (b.counterPending) top += " · Deadly Adaptation";
    else if (b.repeats >= b.repeatLimit - 1 && b.adaptCooldown <= 0) top += " · Đã đọc chiêu";

    ctx.save();
    ctx.textAlign = "center";
    ctx.font = `700 ${Math.max(11, Math.round(s * 0.31))}px ui-sans-serif, system-ui, sans-serif`;
    ctx.strokeStyle = "rgba(0,0,0,0.88)";
    ctx.lineWidth = 3.5;
    ctx.strokeText(top, orig.x, y);
    ctx.fillStyle = color;
    ctx.fillText(top, orig.x, y);
    if (sub) {
      const sy = y + Math.max(14, Math.round(s * 0.36));
      ctx.font = `800 ${Math.max(11, Math.round(s * 0.29))}px ui-sans-serif, system-ui, sans-serif`;
      ctx.strokeText(sub, orig.x, sy);
      ctx.fillStyle = color;
      ctx.fillText(sub, orig.x, sy);
    }
    ctx.restore();
  }

  _drawParticles(state, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this._origin;

    for (let i = 0; i < this.embers.length; i++) {
      const e = this.embers[i];
      const wx = e.x + Math.sin(state.time * 0.65 + e.ph) * 0.55;
      const wy = (e.y + state.time * e.sp) % 4.4;
      this.worldToScreen(wx, e.z, camX, camZ, orig);
      ctx.globalAlpha = 0.16 + 0.38 * Math.sin((wy / 4.4) * Math.PI);
      ctx.fillStyle = e.gold ? "#ffdf96" : "#b89aff";
      const sz = e.s * 2;
      ctx.fillRect(orig.x, orig.y - wy * s, sz, sz);
    }
    ctx.globalAlpha = 1;

    for (let i = 0; i < state.particles.length; i++) {
      const pt = state.particles[i];
      if (pt.life <= 0) continue;
      this.worldToScreen(pt.x, pt.z, camX, camZ, orig);
      ctx.globalAlpha = Math.max(0, pt.life / pt.maxLife);
      ctx.fillStyle = pt.color;
      const sz = pt.size * s;
      ctx.fillRect(orig.x - sz * 0.5, orig.y - pt.y * s - sz * 0.5, sz, sz);
    }
    ctx.globalAlpha = 1;
  }

  _drawPopups(state, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this._origin;
    ctx.save();
    ctx.textAlign = "center";
    ctx.lineWidth = 3.5;
    ctx.strokeStyle = "rgba(0,0,0,0.88)";
    for (let i = 0; i < state.popups.length; i++) {
      const pop = state.popups[i];
      if (pop.life <= 0) continue;
      this.worldToScreen(pop.x, pop.z, camX, camZ, orig);
      const t = 1 - pop.life / pop.maxLife;
      const y = orig.y - (2.15 + t * 1.15) * s;
      ctx.globalAlpha = t > 0.55 ? Math.max(0, (1 - t) / 0.45) : 1;
      ctx.font = `800 ${Math.round((pop.big ? 0.46 : 0.36) * s)}px ui-sans-serif, system-ui, sans-serif`;
      ctx.strokeText(pop.text, orig.x + pop.ox, y);
      ctx.fillStyle = pop.color;
      ctx.fillText(pop.text, orig.x + pop.ox, y);
    }
    ctx.restore();
  }
}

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

// Pre-render nền Đền Tro offscreen + tái sử dụng tint canvas để giữ 60/120 FPS cứng đơ (không dùng ctx.filter).
export class ArenaRenderer {
  constructor(canvas, assets) {
    this.canvas = canvas;
    this.ctx = canvas.getContext("2d", { alpha: false });
    this.assets = assets;
    this.width = 1280;
    this.height = 720;
    this.dpr = 1;
    this.scale = 42; // px per meter

    // Offscreen backdrop tĩnh (chỉ vẽ lại khi resize)
    this.backdrop = document.createElement("canvas");
    this.backdropCtx = this.backdrop.getContext("2d", { alpha: false });
    this.backdropOriginX = 0;
    this.backdropOriginY = 0;

    // Tint canvas tái sử dụng 1 cái cho chớp trắng/đỏ khi trúng đòn
    this.tintCanvas = document.createElement("canvas");
    this.tintCanvas.width = 320;
    this.tintCanvas.height = 240;
    this.tintCtx = this.tintCanvas.getContext("2d");

    // Pre-computed drawables list tránh cấp phát mảng mỗi frame
    this._drawList = [];

    // Pre-computed seed cho tro bay
    this.embers = Array.from({ length: 42 }, (_, i) => ({
      x: ((i * 73) % 1000) / 1000 * 2 - 1,
      z: ((i * 197) % 1000) / 1000 * 2 - 1,
      y: ((i * 53) % 1000) / 1000 * 3.8,
      s: 0.6 + ((i * 31) % 100) / 65,
      sp: 0.25 + ((i * 41) % 100) / 190,
      ph: i * 1.13,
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

    // Tự co giãn để luôn nhìn trọn đấu trường đẹp mắt trên cả màn rộng và điện thoại dọc
    const fitW = this.width / (ARENA.worldHalfW * 2);
    const fitH = this.height / (ARENA.radius * 2 * ARENA.tilt + 6.4);
    this.scale = Math.max(19, Math.min(54, Math.min(fitW, fitH) * 1.04));

    this._buildBackdrop();
  }

  worldToScreen(wx, wz, camX, camZ, out) {
    out.x = this.width * 0.5 + (wx - camX) * this.scale;
    out.y = this.height * 0.54 + (wz - camZ) * this.scale * ARENA.tilt;
    return out;
  }

  screenToWorld(sx, sy, camX, camZ) {
    return {
      x: camX + (sx - this.width * 0.5) / this.scale,
      z: camZ + (sy - this.height * 0.54) / (this.scale * ARENA.tilt),
    };
  }

  _buildBackdrop() {
    const s = this.scale;
    const padX = Math.ceil(ARENA.radius * s + 340);
    const padY = Math.ceil(ARENA.radius * s * ARENA.tilt + 320);
    const bw = padX * 2;
    const bh = padY * 2;
    this.backdrop.width = bw;
    this.backdrop.height = bh;
    this.backdropOriginX = padX;
    this.backdropOriginY = padY;

    const c = this.backdropCtx;
    c.fillStyle = "#08090e";
    c.fillRect(0, 0, bw, bh);

    // Hào quang tím-xanh sâu từ vòm đại thánh đường phía sau
    const bgGlow = c.createRadialGradient(padX, padY - 11 * s * ARENA.tilt, s * 0.8, padX, padY, ARENA.radius * s * 1.65);
    bgGlow.addColorStop(0, "rgba(74, 46, 118, 0.36)");
    bgGlow.addColorStop(0.45, "rgba(22, 26, 42, 0.34)");
    bgGlow.addColorStop(1, "rgba(7, 8, 12, 0)");
    c.fillStyle = bgGlow;
    c.fillRect(0, 0, bw, bh);

    // Tường vòm bắc + cửa kính màu hoa hồng (vẽ procedural nhẹ, 0 asset ngoài)
    const wallY = padY - ARENA.radius * s * ARENA.tilt;
    c.save();
    c.fillStyle = "#121520";
    c.beginPath();
    c.ellipse(padX, padY, (ARENA.radius + 1.15) * s, (ARENA.radius + 1.15) * s * ARENA.tilt, 0, Math.PI, Math.PI * 2);
    c.lineTo(padX + (ARENA.radius + 1.15) * s, wallY - 5.2 * s);
    c.lineTo(padX - (ARENA.radius + 1.15) * s, wallY - 5.2 * s);
    c.closePath();
    c.fill();

    // Cửa kính màu chính giữa hướng bắc
    const winX = padX;
    const winY = wallY - 1.9 * s;
    const winW = 3.2 * s;
    const winH = 3.7 * s;
    const winGrad = c.createLinearGradient(winX, winY - winH * 0.6, winX, winY + winH * 0.4);
    winGrad.addColorStop(0, "#7c52cc");
    winGrad.addColorStop(0.42, "#3f4694");
    winGrad.addColorStop(0.75, "#d88a4a");
    winGrad.addColorStop(1, "#2a1a28");
    c.fillStyle = winGrad;
    c.beginPath();
    c.moveTo(winX - winW * 0.5, winY + winH * 0.36);
    c.lineTo(winX - winW * 0.5, winY - winH * 0.08);
    c.quadraticCurveTo(winX, winY - winH * 0.96, winX + winW * 0.5, winY - winH * 0.08);
    c.lineTo(winX + winW * 0.5, winY + winH * 0.36);
    c.closePath();
    c.fill();

    // Nan đá cửa kính
    c.strokeStyle = "#11131b";
    c.lineWidth = Math.max(2, s * 0.11);
    c.stroke();
    c.beginPath();
    c.moveTo(winX, winY - winH * 0.52);
    c.lineTo(winX, winY + winH * 0.36);
    c.moveTo(winX - winW * 0.5, winY - winH * 0.04);
    c.lineTo(winX + winW * 0.5, winY - winH * 0.04);
    c.stroke();
    c.restore();

    // Bệ viền ngoài đấu trường tròn
    const rx = (ARENA.radius + 0.68) * s;
    const rz = (ARENA.radius + 0.68) * s * ARENA.tilt;
    c.fillStyle = "#191e2a";
    c.beginPath();
    c.ellipse(padX, padY + s * 0.36, rx, rz, 0, 0, Math.PI * 2);
    c.fill();

    // Sàn tròn chính Đền Tro
    const floorRx = ARENA.radius * s;
    const floorRz = ARENA.radius * s * ARENA.tilt;
    c.save();
    c.beginPath();
    c.ellipse(padX, padY, floorRx, floorRz, 0, 0, Math.PI * 2);
    c.clip();

    const floorGrad = c.createRadialGradient(padX, padY - s * 1.4, s * 0.6, padX, padY, floorRx);
    floorGrad.addColorStop(0, "#2f3546");
    floorGrad.addColorStop(0.55, "#232836");
    floorGrad.addColorStop(1, "#161a24");
    c.fillStyle = floorGrad;
    c.fillRect(padX - floorRx, padY - floorRz, floorRx * 2, floorRz * 2);

    // Lát gạch phiến đá đồng tâm + vết nứt tự nhiên
    c.strokeStyle = "rgba(8, 10, 15, 0.42)";
    c.lineWidth = Math.max(1, s * 0.035);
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

    // Lối đá hướng lên đài lửa phía bắc
    c.fillStyle = "rgba(62, 54, 68, 0.28)";
    c.fillRect(padX - 1.45 * s, padY - floorRz, 2.9 * s, floorRz * 2);
    c.strokeStyle = "rgba(218, 186, 134, 0.16)";
    c.lineWidth = Math.max(1, s * 0.045);
    c.beginPath();
    c.moveTo(padX - 1.45 * s, padY - floorRz);
    c.lineTo(padX - 1.45 * s, padY + floorRz);
    c.moveTo(padX + 1.45 * s, padY - floorRz);
    c.lineTo(padX + 1.45 * s, padY + floorRz);
    c.stroke();

    // Hoa văn cổ ngữ trung tâm
    c.strokeStyle = "rgba(214, 184, 132, 0.18)";
    c.lineWidth = Math.max(1.5, s * 0.06);
    c.beginPath();
    c.ellipse(padX, padY, 3.2 * s, 3.2 * s * ARENA.tilt, 0, 0, Math.PI * 2);
    c.stroke();
    c.strokeStyle = "rgba(155, 112, 224, 0.22)";
    c.lineWidth = Math.max(1, s * 0.04);
    c.beginPath();
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2;
      const x1 = padX + Math.cos(a) * 3.1 * s;
      const y1 = padY + Math.sin(a) * 3.1 * s * ARENA.tilt;
      const x2 = padX + Math.cos(a + (Math.PI * 3) / 4) * 3.1 * s;
      const y2 = padY + Math.sin(a + (Math.PI * 3) / 4) * 3.1 * s * ARENA.tilt;
      c.moveTo(x1, y1);
      c.lineTo(x2, y2);
    }
    c.stroke();

    // Tia sáng dịu từ cửa kính đổ lên sàn
    const shaft = c.createLinearGradient(padX, padY - floorRz, padX, padY + 2.2 * s * ARENA.tilt);
    shaft.addColorStop(0, "rgba(158, 122, 232, 0.26)");
    shaft.addColorStop(0.55, "rgba(232, 162, 92, 0.12)");
    shaft.addColorStop(1, "rgba(232, 162, 92, 0)");
    c.fillStyle = shaft;
    c.beginPath();
    c.moveTo(padX - 2.2 * s, padY - floorRz);
    c.lineTo(padX + 2.2 * s, padY - floorRz);
    c.lineTo(padX + 4.8 * s, padY + 2.2 * s * ARENA.tilt);
    c.lineTo(padX - 4.8 * s, padY + 2.2 * s * ARENA.tilt);
    c.closePath();
    c.fill();

    c.restore();

    // Viền đá bo mép đấu trường
    c.strokeStyle = "#484f63";
    c.lineWidth = Math.max(2, s * 0.12);
    c.beginPath();
    c.ellipse(padX, padY, floorRx, floorRz, 0, 0, Math.PI * 2);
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

    // Nội suy camera mượt giữa tick physics
    const camX = state.cam.prevX + (state.cam.x - state.cam.prevX) * interp + state.shakeX;
    const camZ = state.cam.prevZ + (state.cam.z - state.cam.prevZ) * interp + state.shakeZ;

    const pX = state.player.prevX + (state.player.x - state.player.prevX) * interp;
    const pZ = state.player.prevZ + (state.player.z - state.player.prevZ) * interp;
    const bX = state.boss.prevX + (state.boss.x - state.boss.prevX) * interp;
    const bZ = state.boss.prevZ + (state.boss.z - state.boss.prevZ) * interp;

    // 1. Clear & blit backdrop tĩnh
    ctx.fillStyle = "#08090e";
    ctx.fillRect(0, 0, this.width, this.height);
    const bx = Math.round(this.width * 0.5 - camX * s - this.backdropOriginX);
    const by = Math.round(this.height * 0.54 - camZ * s * ARENA.tilt - this.backdropOriginY);
    ctx.drawImage(this.backdrop, bx, by);

    const origin = { x: 0, y: 0 };

    // 2. Ánh lửa động từ 4 chậu lửa
    const flicker = 0.92 + Math.sin(now * 9.3) * 0.05 + Math.cos(now * 14.7) * 0.03;
    ctx.save();
    ctx.globalCompositeOperation = "lighter";
    for (let i = 0; i < ARENA.braziers.length; i++) {
      const bz = ARENA.braziers[i];
      this.worldToScreen(bz.x, bz.z, camX, camZ, origin);
      const r = 4.2 * s * flicker;
      const g = ctx.createRadialGradient(origin.x, origin.y, 0, origin.x, origin.y, r);
      g.addColorStop(0, "rgba(255, 148, 60, 0.22)");
      g.addColorStop(0.45, "rgba(255, 98, 32, 0.08)");
      g.addColorStop(1, "rgba(255, 98, 32, 0)");
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.ellipse(origin.x, origin.y, r, r * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();

    // 3. Các vệt báo đòn trên mặt sàn (Invisible Providence / Unseen Grip / Despair / Hitbox test)
    this._drawGroundTelegraphs(state, bX, bZ, pX, pZ, camX, camZ);

    // 4. Vệt chém người chơi
    if (state.player.slashFX > 0) {
      this._drawPlayerSlash(state, pX, pZ, camX, camZ);
    }

    // 5. Đổ bóng dưới chân (thấp hơn sprite)
    this.worldToScreen(pX, pZ, camX, camZ, origin);
    ctx.fillStyle = "rgba(0, 0, 0, 0.42)";
    ctx.beginPath();
    ctx.ellipse(origin.x, origin.y, 0.48 * s, 0.22 * s, 0, 0, Math.PI * 2);
    ctx.fill();

    if (state.boss.state !== "dead" || state.boss.deathTime < 1.2) {
      this.worldToScreen(bX, bZ, camX, camZ, origin);
      ctx.beginPath();
      ctx.ellipse(origin.x, origin.y, 0.56 * s, 0.25 * s, 0, 0, Math.PI * 2);
      ctx.fill();
    }

    // 6. Vẽ danh sách vật thể sắp xếp theo Z (y-sort) không tạo object thừa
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

    // 7. Bàn tay Invisible Providence khi đang phóng ra
    if (state.boss.castingProvidence && state.boss.state === "attack") {
      this._drawProvidenceHands(state, bX, bZ, camX, camZ);
    }

    // 8. Nhãn trạng thái đầu Subaru
    if (state.boss.state !== "dead") {
      this._drawBossLabel(state, bX, bZ, camX, camZ);
    }

    // 9. Hạt (dust, sparks, embers)
    this._drawParticles(state, camX, camZ);

    // 10. Chữ sát thương nổi
    this._drawPopups(state, camX, camZ);

    // 11. Màn mù Shamak quanh người chơi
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

    // 12. Return by Death tua ngược toàn màn hình
    if (state.rewind.active && state.rewind.currentCanvas) {
      ctx.save();
      ctx.globalAlpha = 0.94;
      ctx.drawImage(state.rewind.currentCanvas, 0, 0, this.width, this.height);
      ctx.globalCompositeOperation = "color";
      ctx.fillStyle = "rgba(150, 118, 220, 0.55)";
      ctx.fillRect(0, 0, this.width, this.height);
      ctx.restore();
      // Scanline nhẹ kiểu băng VHS tua ngược
      ctx.fillStyle = "rgba(255, 255, 255, 0.05)";
      const bandY = ((now * 520) % this.height);
      ctx.fillRect(0, bandY, this.width, 6);
    }
  }

  _drawGroundTelegraphs(state, bX, bZ, pX, pZ, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const boss = state.boss;
    const orig = { x: 0, y: 0 };

    // Invisible Providence: cảnh báo làn tím-đỏ kéo dài 7m
    if (boss.castingProvidence) {
      const progress = boss.state === "windup"
        ? 1 - boss.stateTimer / SUBARU_CFG.providenceWindup
        : 1;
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
        ctx.fillStyle = boss.state === "attack"
          ? "rgba(180, 70, 255, 0.34)"
          : `rgba(190, 62, 118, ${0.16 + progress * 0.24})`;
        ctx.fill();
        ctx.strokeStyle = boss.state === "attack" ? "rgba(232, 174, 255, 0.9)" : `rgba(255, 96, 152, ${0.45 + progress * 0.5})`;
        ctx.lineWidth = 2;
        ctx.stroke();

        // Thanh tiến độ lấp đầy bên trong
        if (boss.state === "windup") {
          const ex = p0.x + ux * progress;
          const ey = p0.y + uy * progress;
          ctx.beginPath();
          ctx.moveTo(p0.x + nx, p0.y + ny);
          ctx.lineTo(ex + nx, ey + ny);
          ctx.lineTo(ex - nx, ey - ny);
          ctx.lineTo(p0.x - nx, p0.y - ny);
          ctx.closePath();
          ctx.fillStyle = "rgba(220, 90, 170, 0.22)";
          ctx.fill();
        }
        ctx.restore();
      }
    }

    // Đòn đấm cận chiến của Subaru
    if (boss.state === "windup" && !boss.castingProvidence && !boss.castingMinya && !boss.markActive && !boss.feinting) {
      const dur = boss.riposte ? SUBARU_CFG.riposteWindup : boss.windupDuration;
      const t = Math.max(0, Math.min(1, 1 - boss.stateTimer / dur));
      this.worldToScreen(bX, bZ, camX, camZ, orig);
      ctx.save();
      ctx.translate(orig.x, orig.y);
      ctx.scale(1, ARENA.tilt);
      ctx.beginPath();
      ctx.moveTo(0, 0);
      ctx.arc(0, 0, SUBARU_CFG.hitReach * s, Math.atan2(boss.lockZ, boss.lockX) - 1.13, Math.atan2(boss.lockZ, boss.lockX) + 1.13);
      ctx.closePath();
      ctx.fillStyle = `rgba(255, 110, 62, ${0.14 + t * 0.28})`;
      ctx.fill();
      ctx.strokeStyle = `rgba(255, 194, 108, ${0.45 + t * 0.5})`;
      ctx.lineWidth = 2;
      ctx.stroke();
      ctx.restore();
    }

    // Vòng mục tiêu Unseen Grip hoặc Despair
    if (boss.markActive) {
      const dur = boss.grabbing ? SUBARU_CFG.gripWindup : SUBARU_CFG.despairWindup;
      const prog = Math.max(0, Math.min(1, 1 - boss.stateTimer / dur));
      this.worldToScreen(boss.markX, boss.markZ, camX, camZ, orig);
      const r = (boss.grabbing ? SUBARU_CFG.gripRadius : 0.92) * s;
      ctx.save();
      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, r, r * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.fillStyle = boss.grabbing ? "rgba(130, 56, 210, 0.24)" : "rgba(62, 132, 224, 0.2)";
      ctx.fill();
      ctx.strokeStyle = boss.grabbing ? "#c484ff" : "#80d2ff";
      ctx.lineWidth = 2.5;
      ctx.stroke();

      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, r * prog, r * prog * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.fillStyle = boss.grabbing ? "rgba(182, 102, 255, 0.32)" : "rgba(128, 210, 255, 0.28)";
      ctx.fill();
      ctx.restore();
    }

    // Vòng hitbox debug (bật trong Bảng test)
    if (state.options.showHitbox) {
      ctx.save();
      ctx.lineWidth = 1.5;
      this.worldToScreen(pX, pZ, camX, camZ, orig);
      ctx.strokeStyle = "rgba(104, 240, 152, 0.8)";
      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, PLAYER_CFG.radius * s, PLAYER_CFG.radius * s * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.stroke();

      this.worldToScreen(bX, bZ, camX, camZ, orig);
      ctx.strokeStyle = "rgba(255, 118, 118, 0.8)";
      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, SUBARU_CFG.radius * s, SUBARU_CFG.radius * s * ARENA.tilt, 0, 0, Math.PI * 2);
      ctx.stroke();

      // Tầm kiếm người chơi
      const aim = Math.atan2(state.player.aimZ, state.player.aimX);
      ctx.strokeStyle = "rgba(248, 220, 130, 0.5)";
      ctx.translate(orig.x, orig.y);
      ctx.setTransform(this.dpr, 0, 0, this.dpr, 0, 0);
      this.worldToScreen(pX, pZ, camX, camZ, orig);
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
    const sweep = state.player.slashSpecial ? 2.6 : 2.1;
    const dir = state.player.combo % 2 === 0 ? -1 : 1;
    const startA = baseAng - sweep * 0.5 * dir;
    const endA = startA + sweep * Math.min(1, p * 1.35) * dir;

    ctx.save();
    ctx.translate(orig.x, orig.y - 0.55 * s);
    ctx.scale(1, ARENA.tilt);
    ctx.globalAlpha = Math.max(0, 1 - p * p);
    ctx.strokeStyle = state.player.slashSpecial
      ? "#9de8ff"
      : state.player.slashEmpowered
      ? "#ffae47"
      : "#ffe6a6";
    ctx.lineWidth = (state.player.slashSpecial ? 0.52 : 0.34) * s * (1 - p * 0.55);
    ctx.lineCap = "round";
    ctx.beginPath();
    ctx.arc(0, 0, reach * 0.85, Math.min(startA, endA), Math.max(startA, endA));
    ctx.stroke();

    ctx.strokeStyle = "#ffffff";
    ctx.lineWidth = Math.max(2, (state.player.slashSpecial ? 0.14 : 0.09) * s * (1 - p * 0.55));
    ctx.beginPath();
    ctx.arc(0, 0, reach * 0.9, Math.min(startA, endA), Math.max(startA, endA));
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
      ctx.globalAlpha = 0.92;
      ctx.drawImage(img, 0, -0.78 * s, len, 1.56 * s);
      ctx.restore();
    }
  }

  _drawGrip(state, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const img = this.assets.handImg;
    const orig = this.worldToScreen(state.boss.gripX, state.boss.gripZ, camX, camZ, { x: 0, y: 0 });
    const rise = Math.min(1, (0.34 - state.boss.gripFX) / 0.12);
    const h = 1.9 * s * rise;
    ctx.save();
    ctx.translate(orig.x, orig.y);
    ctx.rotate(-Math.PI * 0.5);
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage(img, 0, -0.72 * s, h, 1.44 * s);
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
    // Hào quang tím tinh thể
    ctx.fillStyle = "rgba(182, 114, 255, 0.32)";
    ctx.beginPath();
    ctx.ellipse(0, 0, 0.82 * s, 0.44 * s, 0, 0, Math.PI * 2);
    ctx.fill();
    // Khối pha lê sắc
    ctx.fillStyle = "#d9b4ff";
    ctx.strokeStyle = "#5c2aa8";
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(0.68 * s, 0);
    ctx.lineTo(-0.08 * s, -0.24 * s);
    ctx.lineTo(-0.56 * s, 0);
    ctx.lineTo(-0.08 * s, 0.24 * s);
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
    ctx.fillStyle = "#393a4b";
    ctx.fillRect(orig.x - 1.2 * s, orig.y - 0.55 * s, 2.4 * s, 0.72 * s);
    ctx.fillStyle = "#555068";
    ctx.fillRect(orig.x - 1.35 * s, orig.y - 0.68 * s, 2.7 * s, 0.18 * s);
    // Ngọn lửa nhỏ trên bệ
    const pulse = 0.88 + Math.sin(state.time * 7.5) * 0.12;
    const glow = ctx.createRadialGradient(orig.x, orig.y - 1.15 * s, 0, orig.x, orig.y - 1.15 * s, 2.3 * s * pulse);
    glow.addColorStop(0, "rgba(182, 128, 255, 0.5)");
    glow.addColorStop(1, "rgba(182, 128, 255, 0)");
    ctx.fillStyle = glow;
    ctx.beginPath();
    ctx.arc(orig.x, orig.y - 1.15 * s, 2.3 * s * pulse, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#e5ccff";
    ctx.beginPath();
    ctx.arc(orig.x, orig.y - 1.12 * s, 0.24 * s * pulse, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  _drawPillar(p, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this.worldToScreen(p.x, p.z, camX, camZ, { x: 0, y: 0 });
    const w = p.r * 1.45 * s;
    const h = 3.6 * s;
    ctx.fillStyle = "#191c28";
    ctx.fillRect(orig.x - w * 0.5, orig.y - h, w, h);
    ctx.fillStyle = "#2b3145";
    ctx.fillRect(orig.x - w * 0.44, orig.y - h, w * 0.34, h);
    ctx.fillStyle = "#363c50";
    ctx.fillRect(orig.x - w * 0.62, orig.y - 0.3 * s, w * 1.24, 0.34 * s);
  }

  _drawBrazier(b, t, camX, camZ) {
    const ctx = this.ctx;
    const s = this.scale;
    const orig = this.worldToScreen(b.x, b.z, camX, camZ, { x: 0, y: 0 });
    // Chân chậu lửa sắt
    ctx.fillStyle = "#201e26";
    ctx.fillRect(orig.x - 0.28 * s, orig.y - 0.78 * s, 0.56 * s, 0.78 * s);
    ctx.fillStyle = "#3a3234";
    ctx.beginPath();
    ctx.ellipse(orig.x, orig.y - 0.8 * s, 0.52 * s, 0.22 * s, 0, 0, Math.PI * 2);
    ctx.fill();
    // Ngọn lửa pixel ấm
    const fl = Math.sin(t * 11.4) * 0.08 * s;
    ctx.fillStyle = "#ff7c29";
    ctx.beginPath();
    ctx.moveTo(orig.x - 0.3 * s, orig.y - 0.8 * s);
    ctx.quadraticCurveTo(orig.x - 0.08 * s, orig.y - 1.55 * s + fl, orig.x, orig.y - 1.65 * s - fl);
    ctx.quadraticCurveTo(orig.x + 0.1 * s, orig.y - 1.48 * s - fl, orig.x + 0.3 * s, orig.y - 0.8 * s);
    ctx.closePath();
    ctx.fill();
    ctx.fillStyle = "#ffe58f";
    ctx.beginPath();
    ctx.arc(orig.x, orig.y - 1.0 * s, 0.16 * s, 0, Math.PI * 2);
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

    // recommended_pixel_size của Ronin = 0.01255 m/px (chiều cao thế giới 1.6064m)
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

    // Hiệu ứng đỡ kiếm (parry ring)
    if (p.parryLeft > 0) {
      ctx.save();
      ctx.strokeStyle = "rgba(255, 232, 162, 0.9)";
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.arc(orig.x, orig.y - 0.85 * s, 0.72 * s, 0, Math.PI * 2);
      ctx.stroke();
      ctx.restore();
    }

    // Hóa tinh thể khi dính Minya
    if (p.crystalLeft > 0) {
      ctx.save();
      ctx.fillStyle = "rgba(182, 114, 255, 0.42)";
      ctx.strokeStyle = "#e6cdff";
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

    // pixel_size = 0.03125 m/px (trong main.tscn) -> nhân nhẹ cho nổi bật trên 2D
    const drawScale = 0.034 * s;
    const orig = this.worldToScreen(bX, bZ, camX, camZ, { x: 0, y: 0 });
    const dw = Math.round(SUBARU_FRAME_W * drawScale);
    const dh = Math.round(SUBARU_FRAME_H * drawScale);
    const dx = Math.round(orig.x - SUBARU_ORIGIN_X * drawScale);
    const dy = Math.round(orig.y - SUBARU_ORIGIN_Y * drawScale);

    ctx.save();
    if (b.enraged && b.state !== "dead") {
      // Hào quang Cuồng nộ dưới chân
      const g = ctx.createRadialGradient(orig.x, orig.y, 0, orig.x, orig.y, 1.35 * s);
      g.addColorStop(0, "rgba(186, 76, 255, 0.36)");
      g.addColorStop(1, "rgba(186, 76, 255, 0)");
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.ellipse(orig.x, orig.y, 1.35 * s, 1.35 * s * ARENA.tilt, 0, 0, Math.PI * 2);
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

    // Khiên E.M.M (miễn nhiễm sát thương)
    if (b.emmLeft > 0) {
      const r = 1.25 * s;
      const cy = orig.y - 1.15 * s;
      ctx.save();
      ctx.fillStyle = "rgba(154, 118, 255, 0.2)";
      ctx.strokeStyle = "#d9c2ff";
      ctx.lineWidth = 2.5;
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
    ctx.strokeStyle = "rgba(0,0,0,0.85)";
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
    const orig = { x: 0, y: 0 };

    // Tro bay lơ lửng
    ctx.fillStyle = "rgba(255, 198, 128, 0.45)";
    for (let i = 0; i < this.embers.length; i++) {
      const e = this.embers[i];
      const wx = e.x * 11.4 + Math.sin(state.time * 0.6 + e.ph) * 0.5;
      const wz = e.z * 11.4;
      const wy = (e.y + state.time * e.sp) % 4.0;
      this.worldToScreen(wx, wz, camX, camZ, orig);
      ctx.globalAlpha = 0.2 + 0.35 * Math.sin((wy / 4.0) * Math.PI);
      ctx.fillRect(orig.x, orig.y - wy * s, e.s * 2, e.s * 2);
    }
    ctx.globalAlpha = 1;

    // Hạt chiến đấu (sparks / dust / crystal shards)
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
    const orig = { x: 0, y: 0 };
    ctx.save();
    ctx.textAlign = "center";
    ctx.lineWidth = 3.5;
    ctx.strokeStyle = "rgba(0,0,0,0.86)";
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

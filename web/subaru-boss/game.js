import { ArenaRenderer } from "./arena_renderer.js";
import { SoundEngine } from "./audio.js";
import {
  ARENA,
  DIALOGUE,
  PLAYER_CFG,
  STANCES,
  SUBARU_ANIMS,
  SUBARU_CFG,
} from "./subaru_data.js";

const MEMORY_KEY = "vanitas_subaru_memory_v1";
const FIXED_DT = 1 / 60;
const DIRS_8 = ["e", "se", "s", "sw", "w", "nw", "n", "ne"];

function clamp(v, lo, hi) {
  return v < lo ? lo : v > hi ? hi : v;
}

function norm(x, z) {
  const len = Math.hypot(x, z);
  return len > 1e-6 ? [x / len, z / len] : [0, 0];
}

function dirToOctant(x, z) {
  if (Math.hypot(x, z) < 1e-4) return "s";
  const a = Math.atan2(z, x); // 0 = east (+x), PI/2 = south (+z)
  const idx = (Math.round(a / (Math.PI / 4)) + 8) % 8;
  return DIRS_8[idx];
}

function loadMemory() {
  try {
    const raw = localStorage.getItem(MEMORY_KEY);
    if (!raw) return { loops: 0, attack: "", roll: [0, 0], close: false, potion: false };
    const d = JSON.parse(raw);
    return {
      loops: Number(d.loops) || 0,
      attack: typeof d.attack === "string" ? d.attack : "",
      roll: Array.isArray(d.roll) && d.roll.length === 2 ? d.roll : [0, 0],
      close: Boolean(d.close),
      potion: Boolean(d.potion),
    };
  } catch {
    return { loops: 0, attack: "", roll: [0, 0], close: false, potion: false };
  }
}

function saveMemory(mem) {
  try {
    localStorage.setItem(MEMORY_KEY, JSON.stringify(mem));
  } catch {
    // Bỏ qua nếu trình duyệt chặn storage
  }
}

function loadImage(src) {
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.decoding = "async";
    img.onload = () => resolve(img);
    img.onerror = () => reject(new Error("Không tải được ảnh: " + src));
    img.src = src;
  });
}

// DOM cache (không querySelector trong vòng lặp frame)
const ui = {
  canvas: document.getElementById("game"),
  loopBadge: document.getElementById("loop-badge"),
  playerHpFill: document.getElementById("player-hp-fill"),
  playerHpGhost: document.getElementById("player-hp-ghost"),
  playerHpText: document.getElementById("player-hp-text"),
  chipPotion: document.getElementById("chip-potion"),
  chipStance: document.getElementById("chip-stance"),
  chipRoll: document.getElementById("chip-roll"),
  chipParry: document.getElementById("chip-parry"),
  chipSpecial: document.getElementById("chip-special"),
  chipCounter: document.getElementById("chip-counter"),
  bossBar: document.getElementById("boss-bar"),
  bossName: document.getElementById("boss-name"),
  bossHpFill: document.getElementById("boss-hp-fill"),
  bossHpGhost: document.getElementById("boss-hp-ghost"),
  bossHpText: document.getElementById("boss-hp-text"),
  bossMeta: document.getElementById("boss-meta"),
  fpsBadge: document.getElementById("fps-badge"),
  btnAudio: document.getElementById("btn-audio"),
  btnFullscreen: document.getElementById("btn-fullscreen"),
  btnPanel: document.getElementById("btn-panel"),
  btnPanelClose: document.getElementById("btn-panel-close"),
  testPanel: document.getElementById("test-panel"),
  optBossHp: document.getElementById("opt-boss-hp"),
  optHitbox: document.getElementById("opt-hitbox"),
  optShake: document.getElementById("opt-shake"),
  stanceBtns: [...document.querySelectorAll(".seg-btn")],
  memorySummary: document.getElementById("memory-summary"),
  btnRestart: document.getElementById("btn-restart"),
  btnResetMem: document.getElementById("btn-reset-mem"),
  bossDialogue: document.getElementById("boss-dialogue"),
  notice: document.getElementById("notice"),
  rewindBanner: document.getElementById("rewind-banner"),
  startOverlay: document.getElementById("start-overlay"),
  loadingFill: document.getElementById("loading-fill"),
  loadingText: document.getElementById("loading-text"),
  btnStart: document.getElementById("btn-start"),
  deathOverlay: document.getElementById("death-overlay"),
  deathStats: document.getElementById("death-stats"),
  btnRetry: document.getElementById("btn-retry"),
  joystick: document.getElementById("joystick"),
  joystickKnob: document.getElementById("joystick-knob"),
  touchBtns: [...document.querySelectorAll(".t-btn")],
};

class Game {
  constructor(assets) {
    this.assets = assets;
    this.renderer = new ArenaRenderer(ui.canvas, assets);
    this.sound = new SoundEngine();
    this.memory = loadMemory();
    this.started = false;
    this.running = true;

    this.keys = new Set();
    this.mouseScreen = { x: window.innerWidth * 0.5, y: window.innerHeight * 0.4 };
    this.touchMove = { x: 0, z: 0 };
    this.inputBuffer = { action: null, timer: 0 };

    // Cache trạng thái HUD trước đó để chỉ ghi DOM khi có thay đổi
    this._hudCache = {};

    // Pool hạt & popup không tạo rác GC
    this.particles = Array.from({ length: 140 }, () => ({
      life: 0, maxLife: 1, x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, size: 0.1, color: "#fff",
    }));
    this._ptCursor = 0;
    this.popups = Array.from({ length: 24 }, () => ({
      life: 0, maxLife: 1, x: 0, z: 0, ox: 0, text: "", color: "#fff", big: false,
    }));
    this._popCursor = 0;
    this._popLane = 0;

    // Pool vòng xung kích & tàn ảnh (zero GC)
    this.shockwaves = Array.from({ length: 12 }, () => ({
      life: 0, maxLife: 1, x: 0, z: 0, startR: 0.4, endR: 2.2, width: 0.16, color: "#fff",
    }));
    this._swCursor = 0;
    this.afterimages = Array.from({ length: 18 }, () => ({
      life: 0, maxLife: 0.25, kind: "player", x: 0, z: 0, color: "#9ee8ff", frame: null, fi: 0, flipH: false,
    }));
    this._afCursor = 0;
    this._trailTimer = 0;

    // Pool canvas chụp khung Return by Death (400×225 cực nhẹ!)
    this.rewindFrames = [];
    this.rewindMax = 150;
    this.rewindInterval = 0.14;
    this.rewindCaptureLeft = 0.4;

    this.options = {
      showBossHp: false,
      showHitbox: false,
      screenShake: true,
    };

    this.stanceIndex = 0;
    this.resetRound(false);
    this._bindEvents();
    this._refreshMemoryUI();
    this._lastTime = performance.now();
    this._acc = 0;
    this._fpsFrames = 0;
    this._fpsTimer = 0;
    this._raf = requestAnimationFrame((t) => this._loop(t));
  }

  _newPlayer() {
    return {
      x: ARENA.playerSpawn.x,
      z: ARENA.playerSpawn.z,
      prevX: ARENA.playerSpawn.x,
      prevZ: ARENA.playerSpawn.z,
      vx: 0,
      vz: 0,
      kbX: 0,
      kbZ: 0,
      hp: PLAYER_CFG.maxHealth,
      maxHp: PLAYER_CFG.maxHealth,
      potions: PLAYER_CFG.potions,
      isDead: false,
      facing: "n",
      aimX: 0,
      aimZ: -1,
      lastMoveX: 0,
      lastMoveZ: -1,
      weaponDrawn: true,
      sheathActionLeft: 0,
      // Attacks & combo
      attackTimer: 0,
      attackCooldown: 0,
      attackDidHit: false,
      attackX: 0,
      attackZ: -1,
      attackSpecial: false,
      combo: 0,
      comboLeft: 0,
      specialCooldown: 0,
      counterLeft: 0,
      // Slash visual
      slashFX: 0,
      slashFXDur: 0.22,
      slashSpecial: false,
      slashEmpowered: false,
      // Parry / Roll
      parryLeft: 0,
      guardCooldown: 0,
      isRolling: false,
      rollElapsed: 0,
      rollCooldown: 0,
      rollDirX: 0,
      rollDirZ: -1,
      invulnTimer: 0,
      // Subaru status effects
      shamakLeft: 0,
      crystalLeft: 0,
      pullLeft: 0,
      pullX: 0,
      pullZ: 0,
      // Animation
      clipName: "idle_n",
      frameIdx: 0,
      frameTime: 0,
      flashTimer: 0,
      hurtTimer: 0,
      lift: 0,
      damageDealt: 0,
      parryCount: 0,
      perfectDodgeCount: 0,
    };
  }

  _newBoss() {
    return {
      x: ARENA.subaruSpawn.x,
      z: ARENA.subaruSpawn.z,
      prevX: ARENA.subaruSpawn.x,
      prevZ: ARENA.subaruSpawn.z,
      hp: SUBARU_CFG.maxHealth,
      maxHp: SUBARU_CFG.maxHealth,
      regenAcc: 0,
      state: "idle", // idle, chase, evade, windup, attack, recover, dead
      stateTimer: 0,
      enraged: false,
      chaseSpeed: SUBARU_CFG.chaseSpeed,
      windupDuration: SUBARU_CFG.windupDuration,
      recoverDuration: SUBARU_CFG.recoverDuration,
      flipH: false,
      lockX: 0,
      lockZ: 1,
      recoilX: 0,
      recoilZ: 0,
      didHit: false,
      // Evade
      evadeCooldown: 0,
      evadeSide: 1,
      evadeVX: 0,
      evadeVZ: 0,
      evadeStartX: 0,
      evadeStartZ: 0,
      // Invisible Providence
      unlockedHands: 1,
      castingProvidence: false,
      providenceCooldown: 0,
      providenceAngles: [],
      // Unseen Grip & Despair
      markActive: false,
      markX: 0,
      markZ: 0,
      grabbing: false,
      gripCooldown: 0,
      gripFX: 0,
      gripX: 0,
      gripZ: 0,
      stillTime: 0,
      fleeTime: 0,
      despairCooldown: 0,
      // Feint / Riposte
      feinting: false,
      feintCooldown: 0,
      riposte: false,
      // Adaptation
      attacks: {},
      rolls: {},
      wasRolling: false,
      rangeBias: 0,
      drank: false,
      potionWindow: 0,
      lastAttack: "",
      repeats: 0,
      repeatLimit: 4,
      adaptPending: false,
      counterPending: false,
      adaptCooldown: 0,
      // Minya & Shamak & E.M.M
      minyaCooldown: 0,
      castingMinya: false,
      minyaActive: false,
      minyaX: 0,
      minyaZ: 0,
      minyaVX: 0,
      minyaVZ: 0,
      shamakCooldown: 0,
      emmDamage: 0,
      emmLeft: 0,
      emmCooldown: 0,
      // Dialogue
      greetReturn: this.memory.loops > 0,
      sheathAnswered: false,
      lastWordsSpoken: false,
      // Animation
      animName: "idle",
      animElapsed: 0,
      animRate: 1,
      frameGlobal: 0,
      flashTimer: 0,
      deathTime: 0,
    };
  }

  resetRound(autoStart = true) {
    this.time = 0;
    this.hitstop = 0;
    this.shakeMag = 0;
    this.shakeX = 0;
    this.shakeZ = 0;
    this.player = this._newPlayer();
    this.boss = this._newBoss();
    this.cam = {
      x: 0,
      z: (ARENA.playerSpawn.z + ARENA.subaruSpawn.z) * 0.42,
      prevX: 0,
      prevZ: (ARENA.playerSpawn.z + ARENA.subaruSpawn.z) * 0.42,
    };
    this.dialogue = { text: "", left: 0, priority: false };
    this.notice = { text: "", left: 0 };
    this.rewind = { active: false, phase: "none", timer: 0, duration: 0, currentCanvas: null };
    this.rewindFrames.length = 0;
    this.rewindInterval = 0.14;
    this.rewindCaptureLeft = 0.35;
    this.deathDelay = 0;
    this.roundTime = 0;
    for (let i = 0; i < this.particles.length; i++) this.particles[i].life = 0;
    for (let i = 0; i < this.popups.length; i++) this.popups[i].life = 0;
    for (let i = 0; i < this.shockwaves.length; i++) this.shockwaves[i].life = 0;
    for (let i = 0; i < this.afterimages.length; i++) this.afterimages[i].life = 0;
    ui.deathOverlay.classList.add("hidden");
    ui.rewindBanner.classList.add("hidden");
    ui.bossDialogue.classList.add("hidden");
    ui.notice.classList.add("hidden");
    this.inputBuffer.action = null;
    this.inputBuffer.timer = 0;
    this._hudCache = {};
    if (autoStart) this.started = true;
    this._syncHUD();
  }

  _bindEvents() {
    window.addEventListener("resize", () => this.renderer.resize());
    const GAME_CODES = new Set([
      "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight", "Space",
      "ControlLeft", "ControlRight",
    ]);
    const CTRL_BLOCKED = new Set([
      "KeyW", "KeyA", "KeyS", "KeyD", "KeyR", "KeyQ", "KeyE", "KeyF",
      "KeyJ", "KeyK", "KeyM", "Digit1", "Digit2", "Digit3", "Space",
      "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight",
    ]);

    window.addEventListener("keydown", (e) => {
      // Chặn phím tắt trình duyệt khi lỡ bấm Ctrl kết hợp WASD/R/F/E/Q (chừa DevTools Ctrl+Shift+I).
      if (GAME_CODES.has(e.code) || ((e.ctrlKey || e.metaKey) && CTRL_BLOCKED.has(e.code))) {
        e.preventDefault();
      }
      // Tránh Space bấm lại nút UI vừa click (Âm / Test / Toàn MH).
      if (e.code === "Space" && document.activeElement instanceof HTMLButtonElement) {
        document.activeElement.blur();
      }
      this.sound.unlock();
      if (e.repeat) return;
      if (this.started && (e.code === "ControlLeft" || e.code === "ControlRight")) {
        if (this.time - (this._ctrlHintAt || -10) > 6) {
          this._ctrlHintAt = this.time;
          this._showNotice("Dùng Space để lăn né (tránh Ctrl+W)", 1.3);
        }
        return;
      }
      this.keys.add(e.code);
      if (!this.started) {
        if (e.code === "Enter" || e.code === "Space") this.startGame();
        return;
      }
      if (e.code === "KeyR" && !e.ctrlKey && !e.metaKey) {
        this.resetRound(true);
        return;
      }
      if (e.code === "KeyM" && !e.ctrlKey && !e.metaKey) {
        const on = this.sound.toggle();
        ui.btnAudio.textContent = on ? "Âm: Bật" : "Âm: Tắt";
        return;
      }
      if (e.code === "Digit1") this._setStance(0);
      else if (e.code === "Digit2") this._setStance(1);
      else if (e.code === "Digit3") this._setStance(2);
      else if (e.code === "KeyQ") this._buffer("special");
      else if (e.code === "Space") this._buffer("roll");
      else if (e.code === "KeyE") this._usePotion();
      else if (e.code === "KeyF") this._toggleSheath();
      else if (e.code === "KeyJ") this._buffer("attack");
      else if (e.code === "KeyK") this._buffer("parry");
    }, { capture: true, passive: false });
    window.addEventListener("wheel", (e) => {
      if (e.ctrlKey || e.metaKey) e.preventDefault();
    }, { passive: false });
    window.addEventListener("keyup", (e) => this.keys.delete(e.code));
    window.addEventListener("blur", () => this.keys.clear());
    document.addEventListener("visibilitychange", () => {
      if (document.hidden) this.keys.clear();
    });
    document.addEventListener("fullscreenchange", () => {
      const full = Boolean(document.fullscreenElement);
      ui.btnFullscreen.textContent = full ? "Thoát MH" : "Toàn MH";
      if (!full) {
        navigator.keyboard?.unlock?.();
      } else {
        navigator.keyboard?.lock?.([
          "KeyW", "KeyA", "KeyS", "KeyD", "KeyQ", "KeyR",
          "KeyE", "KeyF", "ControlLeft", "ControlRight", "Space",
        ]).catch(() => {});
      }
    });

    ui.canvas.addEventListener("mousemove", (e) => {
      this.mouseScreen.x = e.clientX;
      this.mouseScreen.y = e.clientY;
    });
    ui.canvas.addEventListener("mousedown", (e) => {
      this.sound.unlock();
      if (!this.started || this.rewind.active || this.player.isDead) return;
      this.mouseScreen.x = e.clientX;
      this.mouseScreen.y = e.clientY;
      if (e.button === 0) this._buffer("attack");
      else if (e.button === 2) this._buffer("parry");
    });
    ui.canvas.addEventListener("contextmenu", (e) => e.preventDefault());

    ui.btnStart.addEventListener("click", () => this.startGame());
    ui.btnRetry.addEventListener("click", () => this.resetRound(true));
    ui.btnRestart.addEventListener("click", () => this.resetRound(true));
    ui.btnResetMem.addEventListener("click", () => {
      this.memory = { loops: 0, attack: "", roll: [0, 0], close: false, potion: false };
      saveMemory(this.memory);
      this._refreshMemoryUI();
      this._showNotice("Đã xóa trí nhớ Subaru", 1.2);
    });
    ui.btnAudio.addEventListener("click", () => {
      this.sound.unlock();
      const on = this.sound.toggle();
      ui.btnAudio.textContent = on ? "Âm: Bật" : "Âm: Tắt";
    });
    ui.btnFullscreen.addEventListener("click", () => {
      this.sound.unlock();
      if (document.fullscreenElement) {
        document.exitFullscreen?.().catch(() => {});
      } else {
        document.documentElement.requestFullscreen?.().catch(() => {});
      }
    });
    ui.btnPanel.addEventListener("click", () => {
      const open = ui.testPanel.classList.toggle("hidden") === false;
      ui.btnPanel.setAttribute("aria-expanded", String(open));
    });
    ui.btnPanelClose.addEventListener("click", () => {
      ui.testPanel.classList.add("hidden");
      ui.btnPanel.setAttribute("aria-expanded", "false");
    });
    ui.optBossHp.addEventListener("change", () => {
      this.options.showBossHp = ui.optBossHp.checked;
      this._syncHUD();
    });
    ui.optHitbox.addEventListener("change", () => {
      this.options.showHitbox = ui.optHitbox.checked;
    });
    ui.optShake.addEventListener("change", () => {
      this.options.screenShake = ui.optShake.checked;
    });
    for (const btn of ui.stanceBtns) {
      btn.addEventListener("click", () => this._setStance(Number(btn.dataset.stance)));
    }

    // Touch joystick
    let joyId = null;
    let joyRect = null;
    const updateJoy = (cx, cy) => {
      const maxR = joyRect.width * 0.36;
      const dx = cx - (joyRect.left + joyRect.width * 0.5);
      const dy = cy - (joyRect.top + joyRect.height * 0.5);
      const dist = Math.hypot(dx, dy);
      const k = dist > maxR ? maxR / dist : 1;
      const ox = dx * k;
      const oy = dy * k;
      ui.joystickKnob.style.transform = `translate(calc(-50% + ${ox}px), calc(-50% + ${oy}px))`;
      this.touchMove.x = dist > 6 ? ox / maxR : 0;
      this.touchMove.z = dist > 6 ? oy / maxR : 0;
    };
    ui.joystick.addEventListener("pointerdown", (e) => {
      this.sound.unlock();
      joyId = e.pointerId;
      joyRect = ui.joystick.getBoundingClientRect();
      ui.joystick.setPointerCapture(joyId);
      updateJoy(e.clientX, e.clientY);
    });
    ui.joystick.addEventListener("pointermove", (e) => {
      if (e.pointerId === joyId) updateJoy(e.clientX, e.clientY);
    });
    const endJoy = (e) => {
      if (e.pointerId !== joyId) return;
      joyId = null;
      this.touchMove.x = 0;
      this.touchMove.z = 0;
      ui.joystickKnob.style.transform = "translate(-50%, -50%)";
    };
    ui.joystick.addEventListener("pointerup", endJoy);
    ui.joystick.addEventListener("pointercancel", endJoy);

    for (const tb of ui.touchBtns) {
      tb.addEventListener("pointerdown", (e) => {
        e.preventDefault();
        this.sound.unlock();
        if (!this.started || this.rewind.active || this.player.isDead) return;
        const act = tb.dataset.act;
        if (act === "potion") this._usePotion();
        else this._buffer(act);
      });
    }
  }

  startGame() {
    this.sound.unlock();
    ui.startOverlay.classList.add("hidden");
    this.started = true;
    this.resetRound(true);
  }

  _setStance(idx) {
    this.stanceIndex = idx;
    for (const b of ui.stanceBtns) {
      b.classList.toggle("active", Number(b.dataset.stance) === idx);
    }
    this._showNotice(`Thế kiếm · ${STANCES[idx].name}`, 0.9);
  }

  _buffer(action) {
    this.inputBuffer.action = action;
    this.inputBuffer.timer = 0.14;
  }

  _showNotice(text, dur = 0.85) {
    this.notice.text = text;
    this.notice.left = dur;
  }

  _emitDialogue(text, priority = false) {
    if (this.dialogue.priority && this.dialogue.left > 0 && !priority) return;
    this.dialogue.text = text;
    this.dialogue.priority = priority;
    this.dialogue.left = 3.2;
  }

  _spawnSparks(x, y, z, count, color, speed = 3.8, size = 0.1) {
    for (let i = 0; i < count; i++) {
      const pt = this.particles[this._ptCursor++ % this.particles.length];
      const a = Math.random() * Math.PI * 2;
      const sp = (0.35 + Math.random() * 0.75) * speed;
      pt.x = x;
      pt.y = y;
      pt.z = z;
      pt.vx = Math.cos(a) * sp;
      pt.vz = Math.sin(a) * sp;
      pt.vy = 1.2 + Math.random() * 2.8;
      pt.maxLife = 0.22 + Math.random() * 0.26;
      pt.life = pt.maxLife;
      pt.size = size * (0.7 + Math.random() * 0.6);
      pt.color = color;
    }
  }

  _spawnPopup(x, z, text, color, big = false) {
    const pop = this.popups[this._popCursor++ % this.popups.length];
    pop.x = x;
    pop.z = z;
    pop.ox = [0, -34, 34][this._popLane++ % 3];
    pop.text = text;
    pop.color = color;
    pop.big = big;
    pop.maxLife = big ? 0.92 : 0.72;
    pop.life = pop.maxLife;
  }

  _addShake(mag) {
    if (this.options.screenShake) this.shakeMag = Math.max(this.shakeMag, mag);
  }

  _spawnShockwave(x, z, startR, endR, color, maxLife = 0.34, width = 0.16) {
    const sw = this.shockwaves[this._swCursor++ % this.shockwaves.length];
    sw.x = x;
    sw.z = z;
    sw.startR = startR;
    sw.endR = endR;
    sw.color = color;
    sw.maxLife = maxLife;
    sw.life = maxLife;
    sw.width = width;
  }

  _spawnAfterimage(kind, color, maxLife = 0.24) {
    const af = this.afterimages[this._afCursor++ % this.afterimages.length];
    af.kind = kind;
    af.color = color;
    af.maxLife = maxLife;
    af.life = maxLife;
    if (kind === "boss") {
      af.x = this.boss.x;
      af.z = this.boss.z;
      af.fi = this.boss.frameGlobal;
      af.flipH = this.boss.flipH;
    } else {
      const p = this.player;
      const meta = this.assets.roninMeta;
      const clip = meta.clips[p.clipName] || meta.clips.idle_s;
      const fi = clip.f[Math.min(p.frameIdx, clip.f.length - 1)];
      af.x = p.x;
      af.z = p.z;
      af.frame = meta.frames[fi];
    }
  }

  _refreshMemoryUI() {
    const m = this.memory;
    if (m.loops === 0 && !m.attack && !m.potion && !m.close) {
      ui.memorySummary.textContent = "Chưa có dữ liệu.";
      return;
    }
    const atkName = m.attack === "special" ? "Nguyệt trảm" : m.attack === "slash" ? "Chém thường" : "—";
    const parts = [
      `Vòng lặp: ${m.loops}`,
      `Đòn quen: ${atkName}`,
      `Giữ cự ly: ${m.close ? "Áp sát" : "Tầm xa"}`,
      `Dùng thuốc: ${m.potion ? "Có" : "Không"}`,
    ];
    ui.memorySummary.textContent = parts.join(" · ");
  }

  _rememberFight() {
    const b = this.boss;
    const m = this.memory;
    m.loops += 1;
    let bestAtk = "";
    let bestAtkVal = 0;
    for (const [k, v] of Object.entries(b.attacks)) {
      if (v > bestAtkVal) { bestAtk = k; bestAtkVal = v; }
    }
    if (bestAtk) m.attack = bestAtk;

    let bestRoll = m.roll;
    let bestRollVal = 0;
    for (const [k, v] of Object.entries(b.rolls)) {
      if (v > bestRollVal) {
        bestRollVal = v;
        bestRoll = k.split(",").map(Number);
      }
    }
    m.roll = bestRoll;
    m.close = b.rangeBias > 0;
    m.potion = b.drank;
    saveMemory(m);
    this._refreshMemoryUI();
  }

  _loop(now) {
    const rawDt = Math.min(0.05, Math.max(0, (now - this._lastTime) / 1000));
    this._lastTime = now;

    this._acc += rawDt;
    while (this._acc >= FIXED_DT) {
      this._step(FIXED_DT);
      this._acc -= FIXED_DT;
    }

    const interp = this._acc / FIXED_DT;
    this.renderer.render(this, interp);

    this._fpsFrames++;
    this._fpsTimer += rawDt;
    if (this._fpsTimer >= 0.4) {
      const fps = Math.round(this._fpsFrames / this._fpsTimer);
      ui.fpsBadge.textContent = `${fps} FPS`;
      this._fpsFrames = 0;
      this._fpsTimer = 0;
    }
    this._syncHUD();
    this._raf = requestAnimationFrame((t) => this._loop(t));
  }

  _step(dt) {
    this.time += dt;
    this.cam.prevX = this.cam.x;
    this.cam.prevZ = this.cam.z;
    this.player.prevX = this.player.x;
    this.player.prevZ = this.player.z;
    this.boss.prevX = this.boss.x;
    this.boss.prevZ = this.boss.z;

    // Dialogue & notice timer
    if (this.dialogue.left > 0) this.dialogue.left = Math.max(0, this.dialogue.left - dt);
    if (this.notice.left > 0) this.notice.left = Math.max(0, this.notice.left - dt);

    // Screen shake decay
    if (this.shakeMag > 0.001) {
      this.shakeX = (Math.random() * 2 - 1) * this.shakeMag;
      this.shakeZ = (Math.random() * 2 - 1) * this.shakeMag * 0.7;
      this.shakeMag *= Math.pow(0.0005, dt);
    } else {
      this.shakeX = 0;
      this.shakeZ = 0;
      this.shakeMag = 0;
    }

    // Return by Death rewind mode
    if (this.rewind.active) {
      this._stepRewind(dt);
      return;
    }

    // Hitstop tạo cảm giác chém nặng, đã tay
    if (this.hitstop > 0) {
      this.hitstop = Math.max(0, this.hitstop - dt);
      return;
    }

    // Cập nhật hạt & popup
    for (let i = 0; i < this.particles.length; i++) {
      const pt = this.particles[i];
      if (pt.life <= 0) continue;
      pt.life -= dt;
      pt.x += pt.vx * dt;
      pt.z += pt.vz * dt;
      pt.y = Math.max(0, pt.y + pt.vy * dt);
      pt.vy -= 9.5 * dt;
    }
    for (let i = 0; i < this.popups.length; i++) {
      const pop = this.popups[i];
      if (pop.life > 0) pop.life -= dt;
    }
    for (let i = 0; i < this.shockwaves.length; i++) {
      const sw = this.shockwaves[i];
      if (sw.life > 0) sw.life -= dt;
    }
    for (let i = 0; i < this.afterimages.length; i++) {
      const af = this.afterimages[i];
      if (af.life > 0) af.life -= dt;
    }
    this._trailTimer = Math.max(0, this._trailTimer - dt);

    if (!this.started) {
      this._stepPlayerAnim(dt);
      this._stepBossAnim(dt);
      return;
    }

    this.roundTime += dt;
    if (this.inputBuffer.timer > 0) {
      this.inputBuffer.timer = Math.max(0, this.inputBuffer.timer - dt);
      if (this.inputBuffer.timer === 0) this.inputBuffer.action = null;
    }

    // Chụp khung định kỳ cho Return by Death
    if (this.boss.state !== "dead") {
      this.rewindCaptureLeft -= dt;
      if (this.rewindCaptureLeft <= 0) {
        this._captureRewindFrame();
        this.rewindCaptureLeft = this.rewindInterval;
      }
    }

    this._stepPlayer(dt);
    this._stepBoss(dt);
    this._resolveBodySeparation();

    // Camera bám giữa người chơi & Subaru (rất mượt, không giật)
    const tx = clamp((this.player.x * 0.65 + this.boss.x * 0.35), -4.2, 4.2);
    const tz = clamp((this.player.z * 0.65 + this.boss.z * 0.35), -4.0, 4.6);
    const k = 1 - Math.exp(-7.5 * dt);
    this.cam.x += (tx - this.cam.x) * k;
    this.cam.z += (tz - this.cam.z) * k;
  }

  _captureRewindFrame() {
    if (this.rewindFrames.length >= this.rewindMax) {
      // Giảm mật độ giữ đều cả đầu trận lẫn cuối trận
      this.rewindFrames = this.rewindFrames.filter((_, i) => i % 2 === 0);
      this.rewindInterval *= 2;
    }
    const snap = document.createElement("canvas");
    snap.width = 320;
    snap.height = 180;
    snap.getContext("2d", { alpha: false }).drawImage(ui.canvas, 0, 0, 320, 180);
    this.rewindFrames.push(snap);
  }

  _stepRewind(dt) {
    this.rewind.timer += dt;
    if (this.rewind.phase === "wait") {
      if (this.rewind.timer >= this.rewind.duration) {
        this._captureRewindFrame();
        this.rewind.phase = "play";
        this.rewind.timer = 0;
        this.rewind.duration = clamp(this.rewindFrames.length / 26, 1.3, 4.4);
        ui.rewindBanner.classList.remove("hidden");
        this.sound.rewind();
      }
      return;
    }
    if (this.rewind.phase === "play") {
      const p = clamp(this.rewind.timer / this.rewind.duration, 0, 1);
      const idx = Math.round((this.rewindFrames.length - 1) * (1 - p));
      this.rewind.currentCanvas = this.rewindFrames[idx] || null;
      if (p >= 1) {
        this.rewind.phase = "done";
        this.rewind.timer = 0;
      }
      return;
    }
    if (this.rewind.timer >= 0.32) {
      this.resetRound(true);
      this._emitDialogue(DIALOGUE.greetReturn, false);
    }
  }

  _moveInput() {
    let mx = this.touchMove.x;
    let mz = this.touchMove.z;
    if (this.keys.has("KeyA") || this.keys.has("ArrowLeft")) mx -= 1;
    if (this.keys.has("KeyD") || this.keys.has("ArrowRight")) mx += 1;
    if (this.keys.has("KeyW") || this.keys.has("ArrowUp")) mz -= 1;
    if (this.keys.has("KeyS") || this.keys.has("ArrowDown")) mz += 1;
    const mag = Math.hypot(mx, mz);
    if (mag > 1) { mx /= mag; mz /= mag; }
    return [mx, mz];
  }

  _getAimDir() {
    // Trên cảm ứng nhắm thẳng về Subaru để chém cực đã tay!
    if (window.matchMedia("(pointer: coarse)").matches && this.boss.state !== "dead") {
      return norm(this.boss.x - this.player.x, this.boss.z - this.player.z);
    }
    const world = this.renderer.screenToWorld(this.mouseScreen.x, this.mouseScreen.y, this.cam.x, this.cam.z);
    const [dx, dz] = norm(world.x - this.player.x, world.z - this.player.z);
    return dx === 0 && dz === 0 ? [this.player.lastMoveX, this.player.lastMoveZ] : [dx, dz];
  }

  _applyShamakAim(dx, dz) {
    if (this.player.shamakLeft <= 0) return [dx, dz];
    const ang = ((35 * Math.PI) / 180) * Math.sin(this.player.shamakLeft * 8);
    const c = Math.cos(ang);
    const s = Math.sin(ang);
    return [dx * c - dz * s, dx * s + dz * c];
  }

  _usePotion() {
    const p = this.player;
    if (!this.started || this.rewind.active || p.isDead || p.potions <= 0 || p.hp >= p.maxHp) return;
    p.potions -= 1;
    p.hp = Math.min(p.maxHp, p.hp + PLAYER_CFG.potionHeal);
    this.sound.potion();
    this._spawnPopup(p.x, p.z, `+${PLAYER_CFG.potionHeal}`, "#7ef29a", false);
    this._spawnSparks(p.x, 0.9, p.z, 10, "#7ef29a", 2.4, 0.09);
    this._showNotice("Uống thuốc hồi máu", 0.65);
    // Báo cho Subaru (đọc thói quen dùng thuốc!)
    if (this.boss.state !== "dead" && this.boss.state !== "idle") {
      this.boss.drank = true;
      if (this.memory.potion) this.boss.potionWindow = 1.5;
    }
  }

  _toggleSheath() {
    const p = this.player;
    if (!this.started || this.rewind.active || p.isDead || Math.hypot(p.vx, p.vz) > 0.3 || p.attackTimer > 0) return;
    p.weaponDrawn = !p.weaponDrawn;
    p.sheathActionLeft = 0.34;
    if (!p.weaponDrawn && !this.boss.sheathAnswered && this.boss.state !== "idle" && this.boss.state !== "dead") {
      this.boss.sheathAnswered = true;
      this._emitDialogue(DIALOGUE.sheath, false);
    }
  }

  _tryConsumeInput() {
    const act = this.inputBuffer.action;
    if (!act) return;
    const p = this.player;
    if (p.crystalLeft > 0 || p.isDead || this.rewind.active) return;

    if (act === "roll" && !p.isRolling && p.rollCooldown <= 0) {
      const [mx, mz] = this._moveInput();
      let [dx, dz] = mx !== 0 || mz !== 0 ? norm(mx, mz) : [p.lastMoveX, p.lastMoveZ];
      if (dx === 0 && dz === 0) [dx, dz] = [0, -1];
      p.isRolling = true;
      p.rollElapsed = 0;
      p.rollDirX = dx;
      p.rollDirZ = dz;
      p.rollCooldown = PLAYER_CFG.rollCooldown;
      p.attackTimer = 0;
      p.parryLeft = 0;
      p.facing = dirToOctant(dx, dz);
      p.sheathActionLeft = 0;
      this.sound.roll();
      this._spawnSparks(p.x, 0.1, p.z, 6, "#c2b8a8", 2.0, 0.08);
      this.inputBuffer.action = null;
      return;
    }

    if (act === "parry" && !p.isRolling && p.parryLeft <= 0 && p.guardCooldown <= 0 && p.attackTimer <= 0) {
      p.parryLeft = PLAYER_CFG.parryWindow;
      p.guardCooldown = PLAYER_CFG.guardCooldown;
      p.vx = 0;
      p.vz = 0;
      p.weaponDrawn = true;
      this._showNotice("Đỡ kiếm!", 0.25);
      this.inputBuffer.action = null;
      return;
    }

    if ((act === "attack" || act === "special") && !p.isRolling && p.parryLeft <= 0 && p.attackTimer <= 0 && p.attackCooldown <= 0) {
      const special = act === "special";
      if (special && p.specialCooldown > 0) return;
      const [rawX, rawZ] = this._getAimDir();
      const [ax, az] = this._applyShamakAim(rawX, rawZ);
      p.aimX = ax;
      p.aimZ = az;
      p.attackX = ax;
      p.attackZ = az;
      p.lastMoveX = rawX;
      p.lastMoveZ = rawZ;
      p.facing = dirToOctant(rawX, rawZ);
      p.attackTimer = PLAYER_CFG.attackDuration;
      p.attackCooldown = PLAYER_CFG.attackCooldown;
      p.attackDidHit = false;
      p.attackSpecial = special;
      p.weaponDrawn = true;
      p.sheathActionLeft = 0;
      p.vx = ax * (special ? 2.6 : 1.5);
      p.vz = az * (special ? 2.6 : 1.5);
      if (special) {
        p.specialCooldown = PLAYER_CFG.specialCooldown;
        p.comboLeft = 0;
        p.slashEmpowered = false;
        this._showNotice("Nguyệt trảm", 0.55);
        this._spawnShockwave(p.x, p.z, 0.5, 3.6, "#8ce6ff", 0.36, 0.22);
        this._spawnAfterimage("player", "#92e8ff", 0.28);
      } else {
        p.combo = p.comboLeft > 0 ? (p.combo % 3) + 1 : 1;
        p.comboLeft = PLAYER_CFG.comboWindow;
        p.slashEmpowered = p.counterLeft > 0 || p.combo === 3;
        if (p.combo > 1) this._showNotice(`Liên trảm · ${p.combo}`, 0.45);
      }
      p.slashFXDur = special ? 0.28 : 0.2;
      p.slashFX = p.slashFXDur;
      p.slashSpecial = special;
      this.sound.slash(p.combo, special);
      this._notifyBossAttackStarted(special ? "special" : "slash");
      this.inputBuffer.action = null;
    }
  }

  _stepPlayer(dt) {
    const p = this.player;
    p.flashTimer = Math.max(0, p.flashTimer - dt);
    p.hurtTimer = Math.max(0, p.hurtTimer - dt);
    p.invulnTimer = Math.max(0, p.invulnTimer - dt);
    p.attackCooldown = Math.max(0, p.attackCooldown - dt);
    p.comboLeft = Math.max(0, p.comboLeft - dt);
    p.parryLeft = Math.max(0, p.parryLeft - dt);
    p.guardCooldown = Math.max(0, p.guardCooldown - dt);
    p.rollCooldown = Math.max(0, p.rollCooldown - dt);
    p.specialCooldown = Math.max(0, p.specialCooldown - dt);
    p.counterLeft = Math.max(0, p.counterLeft - dt);
    p.shamakLeft = Math.max(0, p.shamakLeft - dt);
    p.crystalLeft = Math.max(0, p.crystalLeft - dt);
    p.slashFX = Math.max(0, p.slashFX - dt);
    p.sheathActionLeft = Math.max(0, p.sheathActionLeft - dt);

    const [aimX, aimZ] = this._getAimDir();
    p.aimX = aimX;
    p.aimZ = aimZ;

    if (p.isDead) {
      this._stepPlayerAnim(dt);
      this.deathDelay += dt;
      if (this.deathDelay >= 1.15 && ui.deathOverlay.classList.contains("hidden")) {
        ui.deathStats.textContent = `Gây ${p.damageDealt} sát thương · Phản đòn ${p.parryCount} lần · Né hoàn hảo ${p.perfectDodgeCount} lần · Thời gian ${this.roundTime.toFixed(1)}s`;
        ui.deathOverlay.classList.remove("hidden");
      }
      return;
    }

    this._tryConsumeInput();

    // Kéo bởi Unseen Grip
    if (p.pullLeft > 0) {
      p.pullLeft = Math.max(0, p.pullLeft - dt);
      const [dx, dz] = norm(p.pullX - p.x, p.pullZ - p.z);
      const dist = Math.hypot(p.pullX - p.x, p.pullZ - p.z);
      if (dist > 1.2) {
        p.x += dx * 11.5 * dt;
        p.z += dz * 11.5 * dt;
      }
    } else if (p.crystalLeft > 0) {
      p.vx = 0;
      p.vz = 0;
    } else if (p.isRolling) {
      p.rollElapsed += dt;
      p.vx = p.rollDirX * PLAYER_CFG.rollSpeed;
      p.vz = p.rollDirZ * PLAYER_CFG.rollSpeed;
      if (this._trailTimer <= 0) {
        this._trailTimer = 0.048;
        this._spawnAfterimage("player", p.counterLeft > 0 ? "#ffcf66" : "#8dd2ff", 0.2);
      }
      if (p.rollElapsed >= PLAYER_CFG.rollDuration) p.isRolling = false;
    } else if (p.attackTimer > 0) {
      p.attackTimer = Math.max(0, p.attackTimer - dt);
      p.vx *= Math.pow(0.01, dt);
      p.vz *= Math.pow(0.01, dt);
      if (!p.attackDidHit && p.attackTimer <= PLAYER_CFG.attackDuration * 0.72) {
        this._checkPlayerHitBoss();
      }
    } else if (p.parryLeft > 0) {
      p.vx *= Math.pow(0.005, dt);
      p.vz *= Math.pow(0.005, dt);
    } else {
      const [mx, mz] = this._moveInput();
      const sprinting = this.keys.has("ShiftLeft") || this.keys.has("ShiftRight");
      const maxSpd = sprinting ? PLAYER_CFG.runSpeed : PLAYER_CFG.moveSpeed;
      const tvx = mx * maxSpd;
      const tvz = mz * maxSpd;
      const accel = mx !== 0 || mz !== 0 ? PLAYER_CFG.acceleration : PLAYER_CFG.deceleration;
      const dvx = tvx - p.vx;
      const dvz = tvz - p.vz;
      const dlen = Math.hypot(dvx, dvz);
      const step = accel * dt;
      if (dlen <= step) { p.vx = tvx; p.vz = tvz; }
      else { p.vx += (dvx / dlen) * step; p.vz += (dvz / dlen) * step; }
      if (Math.hypot(p.vx, p.vz) > 0.25) {
        const [fx, fz] = norm(p.vx, p.vz);
        p.lastMoveX = fx;
        p.lastMoveZ = fz;
        p.facing = dirToOctant(fx, fz);
      }
    }

    // Knockback tắt dần mượt
    p.kbX *= Math.pow(0.002, dt);
    p.kbZ *= Math.pow(0.002, dt);
    p.x += (p.vx + p.kbX) * dt;
    p.z += (p.vz + p.kbZ) * dt;
    this._clampToArena(p, PLAYER_CFG.radius);
    this._stepPlayerAnim(dt);
  }

  _checkPlayerHitBoss() {
    const p = this.player;
    const b = this.boss;
    if (b.state === "dead") return;
    const dx = b.x - p.x;
    const dz = b.z - p.z;
    const dist = Math.hypot(dx, dz);
    const reach = (p.attackSpecial ? PLAYER_CFG.specialReach : PLAYER_CFG.attackReach) + SUBARU_CFG.radius;
    if (dist > reach) return;
    if (dist > 0.1) {
      const dot = (dx * p.attackX + dz * p.attackZ) / dist;
      if (dot < (p.attackSpecial ? -0.08 : PLAYER_CFG.attackArcCos)) return;
    }
    p.attackDidHit = true;

    let mult = p.attackSpecial
      ? PLAYER_CFG.specialMultiplier
      : PLAYER_CFG.comboMultipliers[Math.max(0, p.combo - 1)];
    if (this.stanceIndex === 0 && p.combo === 3 && !p.attackSpecial) mult *= 1.35;
    if (!p.attackSpecial && p.counterLeft > 0) {
      mult *= 2.0;
      p.counterLeft = 0;
    }
    const crit = Math.random() < PLAYER_CFG.critChance;
    if (crit) mult *= PLAYER_CFG.critMultiplier;

    const dmg = Math.round(PLAYER_CFG.attackDamage * mult);
    const [kx, kz] = norm(dx, dz);
    const dealt = this._damageBoss(dmg, kx, kz, true, crit || p.attackSpecial || p.combo === 3);
    if (dealt > 0) p.damageDealt += dealt;
  }

  _defendHit() {
    const p = this.player;
    const b = this.boss;
    if (p.isDead || p.invulnTimer > 0) return false;
    if (p.parryLeft > 0) {
      p.parryLeft = 0;
      p.attackCooldown = 0;
      p.parryCount += 1;
      if (this.stanceIndex === 1) p.hp = Math.min(p.maxHp, p.hp + 8);
      this.sound.parry();
      this._showNotice("Phản đòn!", 0.65);
      this.hitstop = 0.065;
      this._addShake(0.28);
      this._spawnSparks(p.x, 1.0, p.z, 18, "#ffe79e", 5.8, 0.12);
      this._spawnShockwave(p.x, p.z, 0.4, 2.8, "#ffe79e", 0.34, 0.2);
      const [kx, kz] = norm(b.x - p.x, b.z - p.z);
      const dealt = this._damageBoss(PLAYER_CFG.attackDamage, kx, kz, true, true);
      if (dealt > 0) p.damageDealt += dealt;
      return true;
    }
    if (p.isRolling && p.rollElapsed < PLAYER_CFG.perfectDodgeWindow) {
      p.perfectDodgeCount += 1;
      p.rollCooldown = 0;
      p.counterLeft = PLAYER_CFG.counterDuration;
      if (this.stanceIndex === 2) p.specialCooldown = Math.max(0, p.specialCooldown - 3.0);
      this.sound.perfectDodge();
      this._showNotice("Né hoàn hảo · Chém ×2", 0.9);
      this.hitstop = 0.04;
      this._spawnSparks(p.x, 0.7, p.z, 12, "#9be8ff", 4.2, 0.1);
      this._spawnShockwave(p.x, p.z, 0.3, 2.1, "#9be8ff", 0.32, 0.16);
      this._spawnAfterimage("player", "#ffcf66", 0.3);
      return true;
    }
    return false;
  }

  _damagePlayer(amount, dirX, dirZ, magic = false) {
    const p = this.player;
    if (p.isDead || p.invulnTimer > 0) return false;
    if (p.isRolling && p.rollElapsed < PLAYER_CFG.rollInvuln) return false;
    p.comboLeft = 0;
    p.hp = Math.max(0, p.hp - amount);
    p.attackTimer = 0;
    p.isRolling = false;
    p.hurtTimer = 0.24;
    p.flashTimer = 0.18;
    p.invulnTimer = 0.22;
    if (!magic) {
      p.kbX = dirX * 4.5;
      p.kbZ = dirZ * 4.5;
    }
    this.sound.playerHurt();
    this._addShake(0.24);
    this.hitstop = 0.045;
    this._spawnPopup(p.x, p.z, `−${amount}`, "#ff7070", true);
    this._spawnSparks(p.x, 1.0, p.z, 12, "#ff6868", 4.0, 0.1);
    if (p.hp === 0) {
      p.isDead = true;
      p.vx = 0;
      p.vz = 0;
      p.frameIdx = 0;
      p.frameTime = 0;
    }
    return true;
  }

  _notifyBossAttackStarted(kind) {
    const b = this.boss;
    if (b.state === "dead" || b.state === "idle") return;
    b.attacks[kind] = (b.attacks[kind] || 0) + 1;
    b.repeats = kind === b.lastAttack ? b.repeats + 1 : 1;
    b.lastAttack = kind;
    b.repeatLimit = this.memory.attack === kind ? 3 : 4;
    b.adaptPending = b.repeats >= b.repeatLimit && b.adaptCooldown <= 0;
  }

  _damageBoss(amount, dirX, dirZ, stagger = true, big = false) {
    const b = this.boss;
    if (b.state === "dead" || amount <= 0) return 0;
    if (b.emmLeft > 0) {
      this._spawnPopup(b.x, b.z, "MIỄN", "#d6b8ff", false);
      this._spawnSparks(b.x, 1.1, b.z, 8, "#d6b8ff", 3.5, 0.1);
      return 0;
    }
    const before = b.hp;
    const dmg = Math.min(amount, b.hp);
    b.hp -= dmg;

    // Mở thêm bàn tay Invisible Providence sau mỗi mốc mất 100 HP
    if (b.hp > 0) {
      b.unlockedHands = Math.max(b.unlockedHands, 1 + Math.floor((b.maxHp - b.hp) / 100));
    }
    // Cuồng nộ khi máu <= 50%
    if (!b.enraged && b.hp > 0 && b.hp <= b.maxHp * 0.5) {
      b.enraged = true;
      b.chaseSpeed *= 1.35;
      b.windupDuration *= 0.72;
      b.recoverDuration *= 0.7;
      this._showNotice("Subaru · Cuồng nộ!", 1.2);
      this._spawnSparks(b.x, 1.2, b.z, 22, "#c675ff", 5.5, 0.14);
      this._spawnShockwave(b.x, b.z, 0.5, 4.4, "#c675ff", 0.48, 0.28);
    }

    this.sound.hit(big);
    this._spawnPopup(b.x, b.z, `−${dmg}`, big ? "#ffdc6b" : "#f7d49e", big);
    this._spawnSparks(b.x, 1.1, b.z, big ? 14 : 8, big ? "#ffe292" : "#f4b96c", big ? 5.2 : 3.6, 0.11);
    if (big) {
      this.hitstop = 0.048;
      this._addShake(0.22);
    }

    // Câu trối trước khi kích hoạt Return by Death
    if (!b.lastWordsSpoken && before > 0 && b.hp <= 1) {
      b.lastWordsSpoken = true;
      this._emitDialogue(DIALOGUE.lastWords, true);
    }

    if (b.hp === 0) {
      this._setBossState("dead");
      this._rememberFight();
      this.player.shamakLeft = 0;
      this.rewind.active = true;
      this.rewind.phase = "wait";
      this.rewind.timer = 0;
      this.rewind.duration = Math.max(1.3, this.dialogue.left);
      return dmg;
    }

    // Khiên E.M.M sau mỗi 250 sát thương
    if (b.emmCooldown <= 0) {
      b.emmDamage += dmg;
      if (b.emmDamage >= SUBARU_CFG.emmTriggerDamage) {
        b.emmDamage = 0;
        b.emmLeft = SUBARU_CFG.emmDuration;
        b.emmCooldown = SUBARU_CFG.emmCooldown;
        this.sound.emm();
        this._showNotice("Subaru · E.M.M", 0.9);
        this._spawnShockwave(b.x, b.z, 0.4, 2.9, "#d9c2ff", 0.4, 0.2);
      }
    }

    b.flashTimer = 0.16;
    if (stagger && b.state !== "windup" && b.state !== "attack") {
      this._setBossState("recover", true);
    }
    b.recoilX = dirX * 3.5;
    b.recoilZ = dirZ * 3.5;
    return dmg;
  }

  _setBossState(next, stagger = false) {
    const b = this.boss;
    if (b.markActive && next !== "windup") {
      b.markActive = false;
      if (next === "attack") {
        this._resolveBossMark();
        if (b.state === "dead") return;
        next = "recover";
      }
      b.grabbing = false;
      b.adaptPending = false;
    }
    if (b.feinting && next === "attack") next = "recover";
    if (next !== "windup") { b.feinting = false; b.riposte = false; }
    if (next !== "evade" && next !== "chase") b.counterPending = false;
    if (b.castingProvidence && next !== "windup" && next !== "attack") b.castingProvidence = false;
    if (b.castingMinya && next !== "windup" && next !== "attack") b.castingMinya = false;

    b.state = next;
    b.animElapsed = 0;
    b.animRate = 1;

    if (next === "idle") {
      b.animName = "idle";
    } else if (next === "evade") {
      b.stateTimer = SUBARU_CFG.evadeDuration;
      b.animName = "move";
      b.animRate = 1.8;
    } else if (next === "chase") {
      b.animName = "move";
    } else if (next === "windup") {
      if (Math.abs(b.lockX) > 0.05) b.flipH = b.lockX < 0;
      b.stateTimer = b.castingProvidence ? SUBARU_CFG.providenceWindup : b.windupDuration;
      b.animName = "windup";
      this._fitBossAnim(b.stateTimer);
    } else if (next === "attack") {
      b.stateTimer = SUBARU_CFG.attackDuration;
      b.didHit = false;
      b.animName = "attack";
      this._fitBossAnim(b.stateTimer);
    } else if (next === "recover") {
      b.stateTimer = stagger ? SUBARU_CFG.hitRecoverDuration : b.recoverDuration;
      b.animName = stagger ? "hurt" : "recover";
      this._fitBossAnim(b.stateTimer);
    } else if (next === "dead") {
      b.castingProvidence = false;
      b.castingMinya = false;
      b.minyaActive = false;
      b.deathTime = 0;
      b.animName = "death";
    }

    if (next === "chase" && b.greetReturn) {
      b.greetReturn = false;
      this._emitDialogue(DIALOGUE.greetReturn, false);
    }
  }

  _fitBossAnim(dur) {
    const clip = SUBARU_ANIMS[this.boss.animName];
    let total = 0;
    for (let i = 0; i < clip.d.length; i++) total += clip.d[i] / clip.speed;
    this.boss.animRate = total / Math.max(dur, 0.05);
  }

  _prepareProvidence() {
    const b = this.boss;
    const baseAng = Math.atan2(b.lockZ, b.lockX);
    b.providenceAngles.length = 0;
    for (let i = 0; i < b.unlockedHands; i++) {
      const side = i % 2 === 1 ? 1 : -1;
      const deg = 20 * side * Math.ceil(i * 0.5);
      b.providenceAngles.push(baseAng + (deg * Math.PI) / 180);
    }
    b.castingProvidence = true;
    b.providenceCooldown = SUBARU_CFG.providenceCooldown;
    this.sound.providence();
  }

  _startMark(tx, tz, dur, grabbing) {
    const b = this.boss;
    [b.lockX, b.lockZ] = norm(tx - b.x, tz - b.z);
    b.markActive = true;
    b.grabbing = grabbing;
    b.markX = tx;
    b.markZ = tz;
    this._setBossState("windup");
    b.stateTimer = dur;
    this._fitBossAnim(dur);
  }

  _resolveBossMark() {
    const b = this.boss;
    const p = this.player;
    if (b.grabbing) {
      b.gripFX = 0.34;
      b.gripX = b.markX;
      b.gripZ = b.markZ;
      this.sound.providence();
      if (!p.isDead && Math.hypot(p.x - b.markX, p.z - b.markZ) <= SUBARU_CFG.gripRadius) {
        if (!this._defendHit()) {
          if (this._damagePlayer(SUBARU_CFG.gripDamage, 0, 0, true)) {
            p.pullX = b.x;
            p.pullZ = b.z;
            p.pullLeft = 0.4;
            this._showNotice("Unseen Grip", 0.55);
          }
        }
      }
    } else if (Math.hypot(b.markX, b.markZ) <= ARENA.radius - 0.8) {
      this._spawnSparks(b.x, 0.9, b.z, 10, "#80d2ff", 4.2, 0.11);
      this._spawnAfterimage("boss", "#80d2ff", 0.3);
      this._spawnShockwave(b.x, b.z, 0.3, 1.9, "#80d2ff", 0.3, 0.16);
      b.x = b.markX;
      b.z = b.markZ;
      b.prevX = b.x;
      b.prevZ = b.z;
      this.sound.despair();
      this._spawnSparks(b.x, 0.9, b.z, 12, "#80d2ff", 4.2, 0.11);
      this._spawnShockwave(b.x, b.z, 0.3, 2.4, "#80d2ff", 0.34, 0.18);
    }
  }

  _startMinya(dx, dz) {
    const b = this.boss;
    const dist = Math.hypot(dx, dz);
    const [rx, rz] = norm(this.memory.roll[0], this.memory.roll[1]);
    const lead = Math.min(0.85, dist * 0.2);
    [b.lockX, b.lockZ] = norm(dx + rx * lead, dz + rz * lead);
    b.castingMinya = true;
    b.minyaCooldown = SUBARU_CFG.minyaCooldown;
    this._setBossState("windup");
    this.sound.minya();
  }

  _tryEvade(threatened) {
    const b = this.boss;
    if (b.markActive || b.feinting || b.riposte || b.castingMinya || b.castingProvidence) return;
    if (b.evadeCooldown > 0) return;
    const p = this.player;
    const dx = b.x - p.x;
    const dz = b.z - p.z;
    const dist = Math.hypot(dx, dz);
    if (dist > 2.9 || dist < 0.05) return;
    const ax = dx / dist;
    const az = dz / dist;
    const isRetreat = b.state === "chase" && b.providenceCooldown <= SUBARU_CFG.evadeDuration;
    if (!threatened && !isRetreat) return;
    this._evadeStep(ax, az, threatened);
  }

  _evadeStep(ax, az, threatened) {
    const b = this.boss;
    const sx = -az * b.evadeSide;
    const sz = ax * b.evadeSide;
    const left = norm(sx + ax * 0.5, sz + az * 0.5);
    const right = norm(-sx + ax * 0.5, -sz + az * 0.5);
    const opts = threatened ? [left, right, [ax, az]] : [[ax, az], left, right];
    for (const [ox, oz] of opts) {
      const tx = b.x + ox * SUBARU_CFG.evadeDistance;
      const tz = b.z + oz * SUBARU_CFG.evadeDistance;
      if (Math.hypot(tx, tz) <= ARENA.radius - 0.8) {
        b.evadeSide *= -1;
        b.evadeCooldown = b.enraged ? SUBARU_CFG.evadeCooldownEnraged : SUBARU_CFG.evadeCooldown;
        b.evadeVX = ox * (SUBARU_CFG.evadeDistance / SUBARU_CFG.evadeDuration);
        b.evadeVZ = oz * (SUBARU_CFG.evadeDistance / SUBARU_CFG.evadeDuration);
        this._setBossState("evade");
        return;
      }
    }
  }

  _stepBoss(dt) {
    const b = this.boss;
    const p = this.player;

    b.flashTimer = Math.max(0, b.flashTimer - dt);
    b.gripFX = Math.max(0, b.gripFX - dt);
    b.evadeCooldown = Math.max(0, b.evadeCooldown - dt);
    b.providenceCooldown = Math.max(0, b.providenceCooldown - dt);
    b.adaptCooldown = Math.max(0, b.adaptCooldown - dt);
    b.feintCooldown = Math.max(0, b.feintCooldown - dt);
    b.emmCooldown = Math.max(0, b.emmCooldown - dt);
    b.shamakCooldown = Math.max(0, b.shamakCooldown - dt);
    b.minyaCooldown = Math.max(0, b.minyaCooldown - dt);
    b.potionWindow = Math.max(0, b.potionWindow - dt);
    b.gripCooldown = Math.max(0, b.gripCooldown - dt);
    b.despairCooldown = Math.max(0, b.despairCooldown - dt);
    if (b.emmLeft > 0) b.emmLeft = Math.max(0, b.emmLeft - dt);

    if (b.state === "dead") {
      b.deathTime += dt;
      this._stepBossAnim(dt);
      return;
    }

    // Dragon Blood hồi 10 HP/s
    if (b.hp < b.maxHp) {
      b.regenAcc += dt;
      if (b.regenAcc >= 1.0) {
        b.regenAcc -= 1.0;
        b.hp = Math.min(b.maxHp, b.hp + SUBARU_CFG.regenPerSecond);
      }
    }

    // Di chuyển tên lửa tinh thể Minya
    if (b.minyaActive) {
      b.minyaX += b.minyaVX * dt;
      b.minyaZ += b.minyaVZ * dt;
      if (Math.hypot(b.minyaX - p.x, b.minyaZ - p.z) <= PLAYER_CFG.radius + 0.42 && !p.isDead) {
        if (!this._defendHit()) {
          const [mx, mz] = norm(b.minyaVX, b.minyaVZ);
          if (this._damagePlayer(SUBARU_CFG.minyaDamage, mx, mz, true)) {
            p.crystalLeft = SUBARU_CFG.minyaCrystalTime;
            this._showNotice("Minya · Hóa tinh thể", p.crystalLeft);
            this._spawnSparks(p.x, 1.0, p.z, 16, "#d9b4ff", 4.5, 0.12);
            this._spawnShockwave(p.x, p.z, 0.3, 2.0, "#d9b4ff", 0.34, 0.18);
          }
        }
        b.minyaActive = false;
      } else if (Math.hypot(b.minyaX, b.minyaZ) > ARENA.radius + 1.5) {
        b.minyaActive = false;
      }
    }

    // Ghi nhận thói quen người chơi
    const dist = Math.hypot(p.x - b.x, p.z - b.z);
    if (b.state !== "idle" && !p.isDead) {
      b.rangeBias += dist <= 3.0 ? dt : -dt;
      if (p.isRolling && !b.wasRolling) {
        const key = `${Math.round(p.rollDirX * 10) / 10},${Math.round(p.rollDirZ * 10) / 10}`;
        b.rolls[key] = (b.rolls[key] || 0) + 1;
      }
      b.wasRolling = p.isRolling;
    }

    // Theo dõi đứng yên / chạy trốn
    const pSpd = Math.hypot(p.vx, p.vz);
    b.stillTime = !p.isDead && pSpd < 0.18 ? b.stillTime + dt : 0;
    const [awayX, awayZ] = norm(p.x - b.x, p.z - b.z);
    const awayDot = p.vx * awayX + p.vz * awayZ;
    b.fleeTime = !p.isDead && !p.isRolling && awayDot > 2.0 ? b.fleeTime + dt : 0;

    // Feint / False Opening
    if (b.feinting && b.stateTimer <= 1.0 && !p.isDead && dist <= SUBARU_CFG.hitReach) {
      b.feinting = false;
      b.riposte = true;
      [b.lockX, b.lockZ] = norm(p.x - b.x, p.z - b.z);
      this._setBossState("windup");
      b.stateTimer = SUBARU_CFG.riposteWindup;
      this._fitBossAnim(b.stateTimer);
      this._showNotice("False Opening!", 0.45);
    }

    // Deadly Adaptation
    if (b.adaptPending && !b.markActive) {
      b.adaptPending = false;
      const canStep = b.state === "chase" || (b.state === "windup" && b.stateTimer > b.windupDuration * 0.5);
      if (canStep && !b.feinting && !b.riposte && !b.castingMinya && !b.castingProvidence && !b.minyaActive && !p.isDead) {
        const [ex, ez] = norm(b.x - p.x, b.z - p.z);
        this._evadeStep(ex, ez, true);
        if (b.state === "evade") {
          b.evadeStartX = b.x;
          b.evadeStartZ = b.z;
          b.counterPending = true;
          b.adaptCooldown = SUBARU_CFG.adaptCooldown;
          b.repeats = 0;
        }
      }
    }

    // Né phản xạ khi người chơi chém tới gần
    if (b.state === "chase" || (b.state === "windup" && b.stateTimer > b.windupDuration * 0.5)) {
      const atkDot = dist > 0.05 ? ((b.x - p.x) * p.attackX + (b.z - p.z) * p.attackZ) / dist : 0;
      const threatened = p.attackTimer > PLAYER_CFG.attackDuration * 0.55 && atkDot > 0.4;
      this._tryEvade(threatened);
    }

    let vx = 0;
    let vz = 0;

    if (b.state === "idle") {
      if (!p.isDead && dist <= SUBARU_CFG.detectRange) this._setBossState("chase");
    } else if (b.state === "evade") {
      vx = b.evadeVX;
      vz = b.evadeVZ;
      if (this._trailTimer <= 0) {
        this._trailTimer = 0.05;
        this._spawnAfterimage("boss", "#c694ff", 0.24);
      }
      b.stateTimer -= dt;
      if (b.stateTimer <= 0) this._setBossState("chase");
    } else if (b.state === "chase") {
      if (p.isDead) {
        this._setBossState("idle");
      } else {
        const dx = p.x - b.x;
        const dz = p.z - b.z;
        if (b.counterPending) {
          b.counterPending = false;
          if (Math.hypot(b.x - b.evadeStartX, b.z - b.evadeStartZ) > 0.5) {
            this._emitDialogue(DIALOGUE.adapt, false);
          }
          this._startMinya(dx, dz);
        } else if ((b.stillTime >= 2.0 || b.potionWindow > 0) && b.gripCooldown <= 0 && dist >= 1.5 && !b.minyaActive) {
          b.gripCooldown = SUBARU_CFG.gripCooldown;
          this._startMark(p.x, p.z, SUBARU_CFG.gripWindup, true);
        } else if (b.despairCooldown <= 0 && b.fleeTime >= 0.55 && dist >= 3.0 && !b.minyaActive) {
          const [rx, rz] = norm(p.vx, p.vz);
          const tx = p.x + rx * (pSpd * 0.5 + 1.6);
          const tz = p.z + rz * (pSpd * 0.5 + 1.6);
          if (Math.hypot(tx, tz) <= ARENA.radius - 0.9) {
            b.despairCooldown = SUBARU_CFG.despairCooldown;
            this._startMark(tx, tz, SUBARU_CFG.despairWindup, false);
          }
        } else if (b.hp < b.maxHp * 0.5 && b.feintCooldown <= 0 && dist <= 4.0 && b.emmLeft <= 0 && !b.minyaActive) {
          b.feinting = true;
          b.feintCooldown = SUBARU_CFG.feintCooldown;
          this._setBossState("windup");
          b.stateTimer = SUBARU_CFG.feintDuration;
          b.animName = "hurt";
          this._fitBossAnim(0.4);
        } else if (b.shamakCooldown <= 0 && dist <= (this.memory.close ? 3.0 : 2.5)) {
          p.shamakLeft = SUBARU_CFG.shamakDuration;
          b.shamakCooldown = SUBARU_CFG.shamakCooldown;
          this.sound.shamak();
          this._showNotice("Shamak · Mù và lệch hướng", 1.2);
        } else if (b.minyaCooldown <= 0 && dist >= 3.0 && (b.providenceCooldown > 0 || dist > SUBARU_CFG.providenceLength)) {
          this._startMinya(dx, dz);
        } else if (b.providenceCooldown <= 0 && dist >= 3.0 && dist <= SUBARU_CFG.providenceLength) {
          [b.lockX, b.lockZ] = norm(dx, dz);
          this._prepareProvidence();
          this._setBossState("windup");
        } else if (dist <= SUBARU_CFG.attackRange) {
          [b.lockX, b.lockZ] = norm(dx, dz);
          this._setBossState("windup");
        } else {
          const [mx, mz] = norm(dx, dz);
          vx = mx * b.chaseSpeed;
          vz = mz * b.chaseSpeed;
        }
      }
    } else if (b.state === "windup") {
      b.stateTimer -= dt;
      if (b.stateTimer <= 0) this._setBossState("attack");
    } else if (b.state === "attack") {
      b.stateTimer -= dt;
      if (!b.didHit) this._checkBossHit();
      if (b.stateTimer <= 0) this._setBossState("recover");
    } else if (b.state === "recover") {
      b.stateTimer -= dt;
      if (b.stateTimer <= 0) this._setBossState("chase");
    }

    if (Math.abs(vx) > 0.08) b.flipH = vx < 0;
    b.recoilX *= Math.pow(0.002, dt);
    b.recoilZ *= Math.pow(0.002, dt);
    b.x += (vx + b.recoilX) * dt;
    b.z += (vz + b.recoilZ) * dt;
    this._clampToArena(b, SUBARU_CFG.radius);
    this._stepBossAnim(dt);
  }

  _checkBossHit() {
    const b = this.boss;
    const p = this.player;
    if (b.castingMinya) {
      b.didHit = true;
      b.minyaActive = true;
      b.minyaX = b.x + b.lockX * 0.6;
      b.minyaZ = b.z + b.lockZ * 0.6;
      b.minyaVX = b.lockX * SUBARU_CFG.minyaSpeed;
      b.minyaVZ = b.lockZ * SUBARU_CFG.minyaSpeed;
      b.castingMinya = false;
      return;
    }
    if (p.isDead) return;
    let hx = b.lockX;
    let hz = b.lockZ;

    if (b.castingProvidence) {
      const reach = Math.min(1, 0.25 + 2.25 * (1 - b.stateTimer / SUBARU_CFG.attackDuration)) * SUBARU_CFG.providenceLength;
      let hit = false;
      for (let i = 0; i < b.providenceAngles.length; i++) {
        const ang = b.providenceAngles[i];
        const dx = Math.cos(ang);
        const dz = Math.sin(ang);
        const relX = p.x - b.x;
        const relZ = p.z - b.z;
        const along = relX * dx + relZ * dz;
        const perp = Math.abs(-relX * dz + relZ * dx);
        if (along >= 0 && along <= reach && perp <= SUBARU_CFG.providenceHalfWidth + PLAYER_CFG.radius * 0.45) {
          hx = dx;
          hz = dz;
          hit = true;
          break;
        }
      }
      if (!hit) return;
    } else {
      const dx = p.x - b.x;
      const dz = p.z - b.z;
      const dist = Math.hypot(dx, dz);
      if (dist > SUBARU_CFG.hitReach) return;
      if (dist > 0.05 && (dx * b.lockX + dz * b.lockZ) / dist < SUBARU_CFG.hitArcCos) return;
    }

    if (this._defendHit()) {
      b.didHit = true;
      return;
    }
    if (this._damagePlayer(SUBARU_CFG.attackDamage, hx, hz, false)) {
      b.didHit = true;
    }
  }

  _clampToArena(ent, radius) {
    const maxR = ARENA.radius - radius;
    const d = Math.hypot(ent.x, ent.z);
    if (d > maxR) {
      const k = maxR / d;
      ent.x *= k;
      ent.z *= k;
    }
    // Va chạm mềm với 4 trụ đá
    for (let i = 0; i < ARENA.pillars.length; i++) {
      const pl = ARENA.pillars[i];
      const dx = ent.x - pl.x;
      const dz = ent.z - pl.z;
      const minD = pl.r * 0.72 + radius;
      const pd = Math.hypot(dx, dz);
      if (pd < minD && pd > 1e-4) {
        ent.x = pl.x + (dx / pd) * minD;
        ent.z = pl.z + (dz / pd) * minD;
      }
    }
  }

  _resolveBodySeparation() {
    if (this.boss.state === "dead" || this.player.isDead) return;
    const dx = this.player.x - this.boss.x;
    const dz = this.player.z - this.boss.z;
    const minD = PLAYER_CFG.radius + SUBARU_CFG.radius;
    const d = Math.hypot(dx, dz);
    if (d < minD && d > 1e-4) {
      const push = (minD - d) * 0.5;
      const nx = dx / d;
      const nz = dz / d;
      this.player.x += nx * push;
      this.player.z += nz * push;
      this.boss.x -= nx * push;
      this.boss.z -= nz * push;
    }
  }

  _stepPlayerAnim(dt) {
    const p = this.player;
    const spd = Math.hypot(p.vx, p.vz);
    let targetClip = "";
    if (p.isDead) targetClip = `death_${p.facing}`;
    else if (p.hurtTimer > 0) targetClip = `hurt_${p.facing}`;
    else if (p.isRolling) targetClip = `dodge_${p.facing}`;
    else if (p.attackTimer > 0) targetClip = `attack_${p.facing}`;
    else if (p.sheathActionLeft > 0) targetClip = `${p.weaponDrawn ? "draw" : "sheath"}_${p.facing}`;
    else if (spd > 5.4) targetClip = `run_${p.facing}`;
    else if (spd > 0.3) targetClip = `walk_${p.facing}`;
    else targetClip = `${p.weaponDrawn ? "armed_idle" : "idle"}_${p.facing}`;

    if (targetClip !== p.clipName) {
      p.clipName = targetClip;
      p.frameIdx = 0;
      p.frameTime = 0;
    }
    const clip = this.assets.roninMeta.clips[p.clipName] || this.assets.roninMeta.clips.idle_s;
    const durMs = clip.d[p.frameIdx] || 100;
    p.frameTime += dt * 1000;
    if (p.frameTime >= durMs) {
      p.frameTime -= durMs;
      if (p.frameIdx + 1 < clip.f.length) p.frameIdx += 1;
      else if (clip.l) p.frameIdx = 0;
    }
  }

  _stepBossAnim(dt) {
    const b = this.boss;
    const clip = SUBARU_ANIMS[b.animName] || SUBARU_ANIMS.idle;
    b.animElapsed += dt * b.animRate;
    let total = 0;
    for (let i = 0; i < clip.d.length; i++) total += clip.d[i] / clip.speed;
    let t = clip.loop ? b.animElapsed % total : Math.min(b.animElapsed, total - 1e-4);
    for (let i = 0; i < clip.frames.length; i++) {
      const fd = clip.d[i] / clip.speed;
      if (t < fd || i === clip.frames.length - 1) {
        b.frameGlobal = clip.frames[i];
        return;
      }
      t -= fd;
    }
  }

  _syncHUD() {
    const c = this._hudCache;
    const p = this.player;
    const b = this.boss;

    const loopStr = `Vòng ${this.memory.loops + 1}`;
    if (c.loop !== loopStr) { c.loop = loopStr; ui.loopBadge.textContent = loopStr; }

    const php = `${p.hp}/${p.maxHp}`;
    if (c.php !== php) {
      c.php = php;
      ui.playerHpText.textContent = php;
      const ratio = p.hp / p.maxHp;
      ui.playerHpFill.style.transform = `scaleX(${ratio})`;
      ui.playerHpGhost.style.transform = `scaleX(${ratio})`;
    }

    if (c.pot !== p.potions) { c.pot = p.potions; ui.chipPotion.textContent = `E · Thuốc ×${p.potions}`; }
    const stanceTxt = `${this.stanceIndex + 1} · ${STANCES[this.stanceIndex].name}`;
    if (c.st !== stanceTxt) { c.st = stanceTxt; ui.chipStance.textContent = stanceTxt; }

    const rollTxt = p.isRolling ? "Đang lăn" : p.rollCooldown > 0 ? `Lăn ${p.rollCooldown.toFixed(1)}s` : "Space · Lăn";
    if (c.roll !== rollTxt) {
      c.roll = rollTxt;
      ui.chipRoll.textContent = rollTxt;
      ui.chipRoll.classList.toggle("ready", p.rollCooldown <= 0 && !p.isRolling);
    }

    const parryTxt = p.parryLeft > 0 ? "Đang đỡ" : p.guardCooldown > 0 ? `Đỡ ${p.guardCooldown.toFixed(1)}s` : "Chuột phải · Đỡ";
    if (c.parry !== parryTxt) {
      c.parry = parryTxt;
      ui.chipParry.textContent = parryTxt;
      ui.chipParry.classList.toggle("ready", p.guardCooldown <= 0);
    }

    const qTxt = p.specialCooldown > 0 ? `Q ${p.specialCooldown.toFixed(1)}s` : "Q · Nguyệt trảm";
    if (c.q !== qTxt) {
      c.q = qTxt;
      ui.chipSpecial.textContent = qTxt;
      ui.chipSpecial.classList.toggle("ready", p.specialCooldown <= 0);
    }

    const cntOn = p.counterLeft > 0;
    if (c.cnt !== cntOn) { c.cnt = cntOn; ui.chipCounter.classList.toggle("hidden", !cntOn); }

    const showBar = this.options.showBossHp && this.started && !this.rewind.active;
    if (c.showBar !== showBar) { c.showBar = showBar; ui.bossBar.classList.toggle("hidden", !showBar); }
    if (showBar) {
      const bn = b.enraged ? "Subaru · Cuồng nộ" : "Subaru";
      if (c.bn !== bn) { c.bn = bn; ui.bossName.textContent = bn; }
      const bhp = `${b.hp}/${b.maxHp}`;
      if (c.bhp !== bhp) {
        c.bhp = bhp;
        ui.bossHpText.textContent = bhp;
        const r = b.hp / b.maxHp;
        ui.bossHpFill.style.transform = `scaleX(${r})`;
        ui.bossHpGhost.style.transform = `scaleX(${r})`;
      }
      const meta = `Tay: ${b.unlockedHands} · E.M.M ${b.emmLeft > 0 ? `${b.emmLeft.toFixed(1)}s` : b.emmCooldown > 0 ? `hồi ${b.emmCooldown.toFixed(0)}s` : "sẵn"}`;
      if (c.bmeta !== meta) { c.bmeta = meta; ui.bossMeta.textContent = meta; }
    }

    const dlgOn = this.dialogue.left > 0;
    if (c.dlgOn !== dlgOn || c.dlgText !== this.dialogue.text) {
      c.dlgOn = dlgOn;
      c.dlgText = this.dialogue.text;
      ui.bossDialogue.classList.toggle("hidden", !dlgOn);
      if (dlgOn) ui.bossDialogue.textContent = `Subaru  ·  ${this.dialogue.text}`;
    }

    const notOn = this.notice.left > 0;
    if (c.notOn !== notOn || c.notText !== this.notice.text) {
      c.notOn = notOn;
      c.notText = this.notice.text;
      ui.notice.classList.toggle("hidden", !notOn);
      if (notOn) ui.notice.textContent = this.notice.text;
    }
  }
}

async function boot() {
  let done = 0;
  const total = 4;
  const tick = (label) => {
    done += 1;
    ui.loadingFill.style.width = `${Math.round((done / total) * 100)}%`;
    ui.loadingText.textContent = label;
  };
  try {
    const [roninMeta, roninAtlas, subaruImg, handImg] = await Promise.all([
      fetch("./assets/ronin_atlas.json").then((r) => r.json()).then((d) => { tick("Đã tải metadata Ronin..."); return d; }),
      loadImage("./assets/ronin_atlas.png").then((i) => { tick("Đã tải sprite Ronin..."); return i; }),
      loadImage("./assets/subaru.png").then((i) => { tick("Đã tải sprite Subaru..."); return i; }),
      loadImage("./assets/invisible_providence.png").then((i) => { tick("Đã tải Invisible Providence..."); return i; }),
    ]);
    ui.loadingText.textContent = "Sẵn sàng!";
    ui.btnStart.classList.remove("hidden");
    window.__vanitasSubaru = new Game({ roninMeta, roninAtlas, subaruImg, handImg });
  } catch (err) {
    ui.loadingText.textContent = "Lỗi tải tài nguyên: " + err.message;
  }
}

boot();

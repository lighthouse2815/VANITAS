// Dữ liệu animation và hằng số trích từ scripts/subaru.gd, scripts/enemy.gd, scripts/player.gd và assets/characters/subaru_frames.tres
export const SUBARU_FRAME_W = 112;
export const SUBARU_FRAME_H = 88;
export const SUBARU_COLS = 6;
// Gốc chân nhân vật trong frame 112x88 (tương ứng offset=(0, 6), pixel_size=0.03125 trong main.tscn)
export const SUBARU_ORIGIN_X = 56;
export const SUBARU_ORIGIN_Y = 78;

export const SUBARU_ANIMS = {
  idle: { loop: true, speed: 10, frames: [0, 1], d: [6.2, 5.2] },
  move: { loop: true, speed: 10, frames: [2, 3, 4, 5, 6, 7], d: [0.95, 0.75, 0.8, 0.95, 0.75, 0.8] },
  windup: { loop: false, speed: 10, frames: [8, 9, 10], d: [1.5, 1.8, 3.2] },
  attack: { loop: false, speed: 10, frames: [11, 12], d: [0.6, 1.2] },
  recover: { loop: false, speed: 10, frames: [13, 14, 15], d: [1.6, 1.9, 5.0] },
  hurt: { loop: false, speed: 10, frames: [16, 17], d: [1.0, 1.5] },
  death: { loop: false, speed: 10, frames: [18, 19, 20, 21, 22, 23], d: [1.0, 1.5, 1.7, 1.8, 1.3, 6.0] },
};

export const ARENA = {
  // Đấu trường hình tròn bán kính 12.2m (tương ứng sàn tròn đại thánh đường Đền Tro)
  radius: 12.2,
  // Độ ép trục Z tạo góc nhìn 2.5D nhẹ như Octopath (không quá bẹt, đọc hitbox cực dễ)
  tilt: 0.74,
  // Tỉ lệ hiển thị cơ bản (px / mét ở viewport chuẩn)
  worldHalfW: 13.5,
  playerSpawn: { x: 0, z: 7.4 },
  subaruSpawn: { x: 0, z: -2.4 },
  altar: { x: 0, z: -10.1 },
  braziers: [
    { x: -8.6, z: -6.4 },
    { x: 8.6, z: -6.4 },
    { x: -8.6, z: 5.8 },
    { x: 8.6, z: 5.8 },
  ],
  pillars: [
    { x: -10.8, z: -2.2, r: 0.9 },
    { x: 10.8, z: -2.2, r: 0.9 },
    { x: -6.2, z: -10.0, r: 0.85 },
    { x: 6.2, z: -10.0, r: 0.85 },
  ],
};

export const PLAYER_CFG = {
  maxHealth: 100,
  moveSpeed: 4.8,
  runSpeed: 7.5,
  acceleration: 28.0,
  deceleration: 32.0,
  attackDamage: 20,
  attackCooldown: 0.34,
  attackDuration: 0.22,
  attackReach: 2.35,
  attackArcCos: Math.cos((72 * Math.PI) / 180),
  specialReach: 3.6,
  specialCooldown: 6.0,
  comboWindow: 1.05,
  comboMultipliers: [1.0, 1.25, 1.75],
  specialMultiplier: 2.5,
  critChance: 0.15,
  critMultiplier: 1.5,
  parryWindow: 0.22,
  guardCooldown: 0.85,
  rollSpeed: 10.0,
  rollDuration: 0.34,
  rollInvuln: 0.24,
  perfectDodgeWindow: 0.12,
  rollCooldown: 0.72,
  counterDuration: 1.6,
  potions: 3,
  potionHeal: 35,
  radius: 0.42,
};

export const SUBARU_CFG = {
  maxHealth: 1000,
  regenPerSecond: 10,
  attackDamage: 20,
  detectRange: 11.5,
  chaseSpeed: 2.6,
  leashRange: 21.0,
  attackRange: 1.65,
  hitReach: 2.0,
  hitArcCos: Math.cos((65 * Math.PI) / 180),
  windupDuration: 0.65,
  attackDuration: 0.18,
  recoverDuration: 0.85,
  hitRecoverDuration: 0.25,
  evadeDistance: 2.4,
  evadeDuration: 0.2,
  evadeCooldown: 2.6,
  evadeCooldownEnraged: 1.9,
  providenceLength: 7.0,
  providenceHalfWidth: 0.72,
  providenceWindup: 0.9,
  providenceCooldown: 6.0,
  minyaSpeed: 9.0,
  minyaDamage: 16,
  minyaCooldown: 5.0,
  minyaCrystalTime: 0.85,
  gripDamage: 10,
  gripWindup: 0.8,
  gripCooldown: 10.0,
  gripRadius: 1.05,
  despairWindup: 0.5,
  despairCooldown: 12.0,
  shamakDuration: 3.0,
  shamakCooldown: 15.0,
  feintDuration: 1.4,
  feintCooldown: 14.0,
  riposteWindup: 0.35,
  emmTriggerDamage: 250,
  emmDuration: 1.5,
  emmCooldown: 12.0,
  adaptCooldown: 8.0,
  radius: 0.45,
};

export const STANCES = [
  { id: "flame", name: "Liệt Hỏa", desc: "Nhát 3 liên trảm ×1,35" },
  { id: "spring", name: "Thanh Tuyền", desc: "Phản đòn hồi 8 máu" },
  { id: "wind", name: "Tật Phong", desc: "Né hoàn hảo −3s hồi Q" },
];

export const DIALOGUE = {
  greetReturn: "Lần này... mày định làm gì khác?",
  sheath: "...Tại sao lại dừng tay?",
  adapt: "Tao đã thấy chiêu này quá nhiều lần rồi.",
  lastWords: "Mày thực sự nghĩ giết tao là kết thúc sao?",
};

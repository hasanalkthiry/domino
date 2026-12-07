// منطق قواعد الدومينو 2.0، أُعيد بناؤه من الصفر وفق GAMEPLAY_RULES.md (القرار D-11).
// دوال نقية بلا حالة خارجية. لا يُنسخ شيء من المنطق القديم.
import { DEFAULT_TARGET, SYSTEMS, TARGET_SCORES } from '../types/index.js';
import type { GameSystem, RuleSet, TargetScore, Tile } from '../types/index.js';

export type Rand = (n: number) => number;

// ───────── المجموعة
export function makeDeck(): Tile[] {
  const d: Tile[] = [];
  for (let a = 0; a <= 6; a++) for (let b = a; b <= 6; b++) d.push([a, b]);
  return d;
}
export const pips = (t: Tile) => t[0] + t[1];
export const handPips = (h: Tile[]) => h.reduce((s, t) => s + pips(t), 0);

/** عدد صحيح عشوائي آمن تشفيرياً في [0,n) بلا انحياز (رفض العينات) */
export function cryptoRandInt(n: number): number {
  if (!Number.isInteger(n) || n <= 0 || n > 0x100000000) throw new Error('bad range');
  const limit = Math.floor(0x100000000 / n) * n;
  const buf = new Uint32Array(1);
  for (;;) {
    (globalThis.crypto as Crypto).getRandomValues(buf);
    if (buf[0] < limit) return buf[0] % n;
  }
}
/** خلط Fisher-Yates */
export function shuffle<T>(arr: T[], rand: Rand = cryptoRandInt): T[] {
  const a = arr.slice();
  for (let i = a.length - 1; i > 0; i--) { const j = rand(i + 1); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}

// ───────── الإعدادات
export class RulesError extends Error {}
export function makeRules(input: { system?: unknown; playerCount?: unknown; targetScore?: unknown; turnSeconds?: unknown; disconnectGraceSeconds?: unknown }): RuleSet {
  const system = input.system === undefined ? 'draw' : input.system;
  if (!SYSTEMS.includes(system as GameSystem)) throw new RulesError('نظام لعب غير صالح');
  const playerCount = input.playerCount === undefined ? 2 : input.playerCount;
  if (playerCount !== 2 && playerCount !== 4) throw new RulesError('عدد اللاعبين 2 أو 4 فقط');
  const target = input.targetScore === undefined ? DEFAULT_TARGET : input.targetScore;
  if (typeof target !== 'number' || !(TARGET_SCORES as readonly number[]).includes(target)) throw new RulesError('هدف النقاط غير مسموح');
  const turnSeconds = input.turnSeconds === undefined ? 30 : input.turnSeconds;
  if (typeof turnSeconds !== 'number' || !Number.isInteger(turnSeconds) || turnSeconds < 0 || turnSeconds > 120) throw new RulesError('مؤقت الدور غير صالح');
  const grace = input.disconnectGraceSeconds === undefined ? 60 : input.disconnectGraceSeconds;
  if (typeof grace !== 'number' || !Number.isInteger(grace) || grace < 0 || grace > 600) throw new RulesError('مهلة الانقطاع غير صالحة');
  return { system: system as GameSystem, playerCount, handSize: 7, targetScore: target as TargetScore, turnSeconds, disconnectGraceSeconds: grace };
}
/** الفرق: في الأربعة المقعدان 0 و2 ضد 1 و3 (D-13). في اثنين: كل مقعد جانب */
export const sideOf = (seat: number, playerCount: number) => (playerCount === 4 ? seat % 2 : seat);
export const sideCount = (playerCount: number) => (playerCount === 4 ? 2 : playerCount);
/** هل السحب الفعلي ممكن؟ فقط Classic Draw للاثنين (D-04، D-06) */
export const drawEnabled = (r: RuleSet) => r.system === 'draw' && r.playerCount === 2;

// ───────── التوزيع
export interface Deal { hands: Tile[][]; stock: Tile[]; outOfPlay: Tile[] }
export function deal(rules: RuleSet, rand: Rand = cryptoRandInt): Deal {
  const deck = shuffle(makeDeck(), rand);
  const hands: Tile[][] = [];
  for (let i = 0; i < rules.playerCount; i++) hands.push(deck.splice(0, rules.handSize));
  // ما بقي: 14 (لاعبان) أو 0 (أربعة). مخزون السحب فقط في Classic Draw للاثنين، وإلا خارج اللعب.
  if (drawEnabled(rules)) return { hands, stock: deck, outOfPlay: [] };
  return { hands, stock: [], outOfPlay: deck };
}

// ───────── الحركة
export const canPlaceOn = (t: Tile, end: number | null) => end === null || t[0] === end || t[1] === end;
export const legalMoves = (hand: Tile[], left: number | null, right: number | null): Tile[] =>
  hand.filter(t => canPlaceOn(t, left) || canPlaceOn(t, right));
export const hasLegalMove = (hand: Tile[], left: number | null, right: number | null) => legalMoves(hand, left, right).length > 0;
/** يعيد الحجر موجّهاً ليلاصق الطرف المطلوب؛ يعيد null إن لم يطابق */
export function orient(t: Tile, side: 'left' | 'right', left: number, right: number): Tile | null {
  if (side === 'left') { if (t[1] === left) return [t[0], t[1]]; if (t[0] === left) return [t[1], t[0]]; return null; }
  if (t[0] === right) return [t[0], t[1]]; if (t[1] === right) return [t[1], t[0]]; return null;
}

/** نهاية الجولة بالإقفال: لا حركة لأي لاعب والمخزون فارغ (U-08) */
export function isBlocked(hands: Tile[][], stockCount: number, left: number | null, right: number | null): boolean {
  if (stockCount > 0) return false;
  return hands.every(h => !hasLegalMove(h, left, right));
}

// ───────── الاحتساب (D-08، D-09)
export interface RoundScore {
  reason: 'domino' | 'blocked';
  /** الجانب الفائز أو null (تعادل الإقفال) */
  winnerSide: number | null;
  points: number;
  /** مجموع المتبقي لكل جانب */
  remaining: number[];
}
export function scoreRound(hands: Tile[][], playerCount: 2 | 4, dominoSeat: number | null): RoundScore {
  const n = sideCount(playerCount);
  const remaining = new Array(n).fill(0);
  hands.forEach((h, seat) => { remaining[sideOf(seat, playerCount)] += handPips(h); });
  if (dominoSeat !== null) {
    const w = sideOf(dominoSeat, playerCount);
    // الفائز يأخذ مجموع ما تبقى عند الجانب الخاسر (في الأربعة: الخصمان معاً)
    const points = remaining.reduce((s, v, i) => (i === w ? s : s + v), 0);
    return { reason: 'domino', winnerSide: w, points, remaining };
  }
  const min = Math.min(...remaining);
  const lows = remaining.filter(v => v === min).length;
  if (lows > 1) return { reason: 'blocked', winnerSide: null, points: 0, remaining }; // تعادل: صفر
  const w = remaining.indexOf(min);
  const points = remaining.reduce((s, v, i) => (i === w ? s : s + v), 0); // كامل مجموع الخاسر لا الفارق
  return { reason: 'blocked', winnerSide: w, points, remaining };
}

export const matchWinnerSide = (sideScores: number[], target: number): number => sideScores.findIndex(s => s >= target);

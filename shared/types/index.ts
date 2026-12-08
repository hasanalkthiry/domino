// أنواع مشتركة بين الخادم والعميل. القواعد الرسمية 2.0 (GAMEPLAY_RULES.md)

export type Tile = [number, number];

/** نظام اللعب: Classic Draw أو Block (القرار D-05) */
export type GameSystem = 'draw' | 'block';
export const SYSTEMS: readonly GameSystem[] = ['draw', 'block'];

/** قيم الهدف الثابتة فقط (القرار D-10). الافتراضي 100. لا إدخال حر. */
export const TARGET_SCORES = [20, 50, 100, 150, 200, 250, 300, 350, 400, 450, 500] as const;
export type TargetScore = (typeof TARGET_SCORES)[number];
export const DEFAULT_TARGET: TargetScore = 100;

export interface RuleSet {
  system: GameSystem;
  /** عدد اللاعبين: 2 أو 4 فقط */
  playerCount: 2 | 4;
  /** 7 دائماً (D-03) */
  handSize: 7;
  targetScore: TargetScore;
  /** مؤقت الدور بالثواني (0 = بلا مؤقت). غير محسوم رسمياً: U-04 */
  turnSeconds: number;
  /** مهلة إعادة الاتصال بالثواني. غير محسوم رسمياً: U-13 */
  disconnectGraceSeconds: number;
}

export interface RoundLogEntry {
  roundNo: number;
  /** المقعد البادئ المختار بالقرعة (D-07، D-14) */
  starterSeat: number;
  /** ترتيب الأدوار (مقاعد) */
  turnOrder: number[];
  endReason: 'domino' | 'blocked' | null;
  /** الجانب الفائز: المقعد (لاعبان) أو الفريق 0/1 (أربعة). null للتعادل */
  winnerSide: number | null;
  points: number;
  /** مجموع ما تبقى لكل جانب عند الإنهاء */
  remainingPips: number[];
  /** رصيد كل جانب بعد الجولة */
  scoresAfter: number[];
}

export interface PlayerPublic {
  id: string; username: string; displayName: string; avatarUrl: string | null;
  seat: number; tileCount: number; connected: boolean; score: number;
}
export interface BoardPlacedTile { tile: Tile; by: string; seq: number }
export interface MatchStateForPlayer {
  matchId: string; system: GameSystem; rules: RuleSet;
  board: BoardPlacedTile[]; leftEnd: number | null; rightEnd: number | null;
  players: PlayerPublic[]; yourHand: Tile[]; yourSeat: number;
  currentTurnSeat: number; turnDeadlineAt: number | null;
  /** مخزون السحب القابل للسحب فعلاً (0 في الأربعة وفي Block) */
  boneyardCount: number; roundNo: number; status: 'playing' | 'round-end' | 'finished';
  starterSeat: number; turnOrder: number[];
  /** رصيد كل جانب: مقعد (لاعبان) أو فريق (أربعة) */
  sideScores: number[];
  lastEvent: string | null;
}

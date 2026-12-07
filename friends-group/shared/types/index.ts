// أنواع مشتركة بين الخادم والعميل

export type GameMode = 'classic' | 'yemeni';
export type Tile = [number, number];

export interface RuleSet {
  mode: GameMode;
  /** عدد اللاعبين: 2 أو 4 */
  playerCount: 2 | 4;
  /** حجم اليد الابتدائية */
  handSize: number;
  /** السحب من الكومة مسموح (وإلا تمرير مباشر) */
  drawAllowed: boolean;
  /** السحب حتى إيجاد حجر صالح أم حجر واحد فقط لكل دور */
  drawUntilPlayable: boolean;
  /** نقاط الهدف لنهاية المباراة */
  targetScore: number;
  /** من يبدأ: أعلى دبل، أم صاحب الستة المزدوجة، أم عشوائي */
  starter: 'highest-double' | 'double-six' | 'random';
  /** عند الإقفال: صاحب أقل نقاط متبقية يكسب الفارق أم مجموع نقاط الجميع */
  blockedScoring: 'difference' | 'all-pips';
  /** عند الدومينو: الفائز يكسب مجموع نقاط أحجار الخصوم */
  dominoScoring: 'opponents-pips';
  /** مؤقت الدور بالثواني (0 = بلا مؤقت) */
  turnSeconds: number;
  /** عند انتهاء المؤقت: حركة تلقائية أم تمرير */
  onTimeout: 'auto-play' | 'pass';
  /** لعب جماعي (4 لاعبين = فريقان متقابلان) */
  teams: boolean;
  /** تخطيط الفرق: الافتراضي مقاعد متقابلة، أو '1v3' (لاعب ضد ثلاثة) */
  layout?: 'default' | '1v3';
  /** مهلة إعادة الاتصال بالثواني قبل اعتبار اللاعب منسحباً */
  disconnectGraceSeconds: number;
}

export const CLASSIC_RULES: RuleSet = {
  mode: 'classic', playerCount: 2, handSize: 7, drawAllowed: true,
  drawUntilPlayable: true, targetScore: 100, starter: 'highest-double',
  blockedScoring: 'difference', dominoScoring: 'opponents-pips',
  turnSeconds: 30, onTimeout: 'auto-play', teams: false, disconnectGraceSeconds: 60,
};

/**
 * الدومينو اليمني: قالب قابل للضبط — القيم الافتراضية أدناه مبدئية بانتظار
 * تأكيد القواعد المحلية من صاحب المشروع (لا نفترض قواعد موحدة).
 * كل حقل يمكن تعديله من لوحة الإدارة أو عند إنشاء الغرفة.
 */
export const YEMENI_RULES: RuleSet = {
  mode: 'yemeni', playerCount: 4, handSize: 7, drawAllowed: false,
  drawUntilPlayable: false, targetScore: 151, starter: 'double-six',
  blockedScoring: 'all-pips', dominoScoring: 'opponents-pips',
  turnSeconds: 30, onTimeout: 'pass', teams: true, disconnectGraceSeconds: 60,
};

export type PublicTile = Tile;
export interface PlayerPublic {
  id: string; username: string; displayName: string; avatarUrl: string | null;
  seat: number; tileCount: number; connected: boolean; score: number;
}
export interface BoardPlacedTile { tile: Tile; by: string; seq: number }
export interface MatchStateForPlayer {
  matchId: string; mode: GameMode; rules: RuleSet;
  board: BoardPlacedTile[]; leftEnd: number | null; rightEnd: number | null;
  players: PlayerPublic[]; yourHand: Tile[]; yourSeat: number;
  currentTurnSeat: number; turnDeadlineAt: number | null;
  boneyardCount: number; roundNo: number; status: 'playing' | 'round-end' | 'finished';
  lastEvent: string | null;
}

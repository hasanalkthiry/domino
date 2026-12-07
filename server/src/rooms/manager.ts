// إدارة الغرف والمباريات الحية في الذاكرة + استعادة من قاعدة البيانات
import { customAlphabet } from 'nanoid';
import { MatchEngine, type EngineEvents, type MatchResult } from '../game-engine/match.js';
import { CLASSIC_RULES, YEMENI_RULES } from '../../../shared/types/index.js';
import type { RuleSet } from '../../../shared/types/index.js';

const genCode = customAlphabet('ABCDEFGHJKMNPQRSTUVWXYZ23456789', 6);

export interface LobbyPlayer { id: string; username: string; displayName: string; seat: number; isHost: boolean; connected: boolean }
export interface RoomOptions {
  name: string; mode: 'classic' | 'yemeni'; maxPlayers: 2 | 4; isPrivate: boolean;
  turnSeconds: number; targetScore: number; allowSpectators: boolean; autoStart: boolean;
}
export interface Room {
  code: string; hostId: string; status: 'lobby' | 'playing'; opts: RoomOptions;
  players: { id: string; username: string; displayName: string; connected: boolean }[];
  spectators: { id: string; displayName: string }[];
  engine: MatchEngine | null; matchDbId: string | null;
  createdAt: number;
}

export interface RoomHub {
  broadcastLobby(room: Room): void;
  sendTo(userId: string, event: string, payload: any): void;
  broadcastRoom(code: string, event: string, payload: any): void;
  persistMatchStart(room: Room): Promise<string>;
  persistMatchEnd(room: Room, result: MatchResult): Promise<void>;
  persistSnapshot(matchDbId: string, json: string): Promise<void>;
  loadSnapshot(matchDbId: string): Promise<string | null>;
}

export class RoomManager {
  rooms = new Map<string, Room>();
  constructor(private hub: RoomHub) {}

  private rulesFor(opts: RoomOptions): RuleSet {
    const base = opts.mode === 'yemeni' ? { ...YEMENI_RULES } : { ...CLASSIC_RULES };
    base.playerCount = opts.maxPlayers as 2 | 4;
    base.turnSeconds = opts.turnSeconds;
    base.targetScore = opts.targetScore;
    return base;
  }

  create(host: { id: string; username: string; displayName: string }, opts: RoomOptions): Room {
    let code = genCode();
    while (this.rooms.has(code)) code = genCode();
    const room: Room = {
      code, hostId: host.id, status: 'lobby', opts,
      players: [{ ...host, connected: true }], spectators: [],
      engine: null, matchDbId: null, createdAt: Date.now(),
    };
    this.rooms.set(code, room);
    return room;
  }

  join(code: string, user: { id: string; username: string; displayName: string }): { room?: Room; error?: string; spectator?: boolean } {
    const room = this.rooms.get(code.toUpperCase());
    if (!room) return { error: 'الغرفة غير موجودة' };
    const existing = room.players.find(p => p.id === user.id);
    if (existing) { existing.connected = true; return { room }; }
    if (room.status === 'playing') {
      // استعادة مقعد لاعب منقطع؟ المقاعد تُدار في engine عبر rejoin
      if (room.opts.allowSpectators) { room.spectators.push({ id: user.id, displayName: user.displayName }); return { room, spectator: true }; }
      return { error: 'المباراة جارية' };
    }
    if (room.players.length >= room.opts.maxPlayers) return { error: 'الغرفة ممتلئة' };
    room.players.push({ ...user, connected: true });
    if (room.opts.autoStart && room.players.length === room.opts.maxPlayers) this.start(room, room.hostId);
    return { room };
  }

  leave(code: string, userId: string) {
    const room = this.rooms.get(code.toUpperCase());
    if (!room) return;
    room.spectators = room.spectators.filter(s => s.id !== userId);
    if (room.status === 'lobby') {
      room.players = room.players.filter(p => p.id !== userId);
      if (room.hostId === userId) room.hostId = room.players[0]?.id ?? '';
      if (room.players.length === 0) { this.rooms.delete(room.code); return; }
    } else if (room.engine) {
      room.engine.quit(userId);
      room.players = room.players.filter(p => p.id !== userId);
    }
    this.hub.broadcastLobby(room);
  }

  kick(code: string, hostId: string, userId: string): string | null {
    const room = this.rooms.get(code.toUpperCase());
    if (!room) return 'الغرفة غير موجودة';
    if (room.hostId !== hostId) return 'المضيف فقط يمكنه الطرد';
    if (userId === hostId) return 'لا يمكنك طرد نفسك';
    if (room.status !== 'lobby') return 'لا يمكن الطرد أثناء المباراة';
    room.players = room.players.filter(p => p.id !== userId);
    this.hub.sendTo(userId, 'room:kicked', { code: room.code });
    this.hub.broadcastLobby(room);
    return null;
  }

  async start(room: Room, byUserId: string): Promise<string | null> {
    if (room.status !== 'lobby') return 'المباراة بدأت';
    if (room.hostId !== byUserId && !room.opts.autoStart) return 'المضيف فقط يبدأ';
    if (room.players.length < 2) return 'يلزم لاعبان على الأقل';
    if (room.players.length < room.opts.maxPlayers && room.opts.autoStart && room.hostId !== byUserId) return 'الغرفة لم تكتمل';
    const rules = this.rulesFor(room.opts);
    room.matchDbId = await this.hub.persistMatchStart(room);
    const events: EngineEvents = {
      onState: (pid, state) => this.hub.sendTo(pid, 'match:state', state),
      onNotice: (text) => this.hub.broadcastRoom(room.code, 'match:notice', text),
      onSnapshot: (json) => { if (room.matchDbId) this.hub.persistSnapshot(room.matchDbId, json).catch(() => {}); },
      onEnd: (result) => {
        this.hub.persistMatchEnd(room, result).catch(() => {});
        this.hub.broadcastRoom(room.code, 'match:ended', result);
      },
    };
    room.engine = new MatchEngine(room.matchDbId!, room.players.map(p => ({ id: p.id, username: p.username, displayName: p.displayName, avatarUrl: null })), rules, events);
    room.status = 'playing';
    this.hub.broadcastRoom(room.code, 'match:started', { code: room.code });
    this.hub.broadcastLobby(room);
    return null;
  }

  rematch(code: string, userId: string): string | null {
    const room = this.rooms.get(code.toUpperCase());
    if (!room || !room.engine?.isFinished()) return 'لا مباراة منتهية';
    room.status = 'lobby';
    room.engine = null;
    this.hub.broadcastLobby(room);
    return null;
  }

  findPublic(): { code: string; name: string; mode: string; players: number; maxPlayers: number; isPrivate: boolean; status: string }[] {
    return [...this.rooms.values()]
      .filter(r => !r.opts.isPrivate && r.status === 'lobby')
      .map(r => ({ code: r.code, name: r.opts.name, mode: r.opts.mode, players: r.players.length, maxPlayers: r.opts.maxPlayers, isPrivate: false, status: r.status }));
  }

  quickMatch(user: { id: string; username: string; displayName: string }, mode: 'classic' | 'yemeni'): Room {
    const open = [...this.rooms.values()].find(r =>
      !r.opts.isPrivate && r.status === 'lobby' && r.opts.mode === mode &&
      r.opts.autoStart && r.players.length < r.opts.maxPlayers &&
      !r.players.some(p => p.id === user.id));
    if (open) { this.join(open.code, user); return open; }
    return this.create(user, {
      name: `مباراة سريعة`, mode, maxPlayers: mode === 'yemeni' ? 4 : 2,
      isPrivate: false, turnSeconds: 30, targetScore: mode === 'yemeni' ? 151 : 100,
      allowSpectators: true, autoStart: true,
    });
  }

  lobbyState(room: Room, inviteBase: string) {
    return {
      code: room.code, name: room.opts.name, mode: room.opts.mode, status: room.status,
      isPrivate: room.opts.isPrivate, maxPlayers: room.opts.maxPlayers, hostId: room.hostId,
      inviteUrl: `${inviteBase}/room/${room.code}`,
      players: room.players.map((p, i) => ({ id: p.id, username: p.username, displayName: p.displayName, seat: i, isHost: p.id === room.hostId, connected: p.connected })),
    };
  }

  get(code: string) { return this.rooms.get(code.toUpperCase()); }
  countOpen() { return [...this.rooms.values()].filter(r => r.status === 'lobby').length; }
  countPlaying() { return [...this.rooms.values()].filter(r => r.status === 'playing').length; }
}

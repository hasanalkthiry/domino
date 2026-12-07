import { describe, it, expect } from 'vitest';
import { RoomManager, type RoomHub, type Room } from './manager';

function mockHub() {
  const sent: { userId: string; event: string; payload: any }[] = [];
  const hub: RoomHub = {
    broadcastLobby: () => {},
    sendTo: (userId, event, payload) => sent.push({ userId, event, payload }),
    broadcastRoom: () => {},
    persistMatchStart: async () => 'db-' + Math.random().toString(36).slice(2),
    persistMatchEnd: async () => {},
    persistSnapshot: async () => {},
    loadSnapshot: async () => null,
  };
  return { hub, sent };
}
const u = (id: string) => ({ id, username: id, displayName: id.toUpperCase() });
const opts = { name: 'غرفة', mode: 'classic' as const, maxPlayers: 2 as const, isPrivate: false, turnSeconds: 0, targetScore: 100, allowSpectators: true, autoStart: false };

describe('RoomManager', () => {
  it('إنشاء غرفة برمز فريد والمضيف داخلها', () => {
    const m = new RoomManager(mockHub().hub);
    const r = m.create(u('p1'), opts);
    expect(r.code.length).toBe(6);
    expect(r.players[0].id).toBe('p1');
    expect(r.hostId).toBe('p1');
  });
  it('الانضمام حتى الامتلاء ثم الرفض', () => {
    const m = new RoomManager(mockHub().hub);
    const r = m.create(u('p1'), opts);
    expect(m.join(r.code, u('p2')).error).toBeUndefined();
    expect(m.join(r.code, u('p3')).error).toBe('الغرفة ممتلئة');
  });
  it('المغادرة تنقل الضيافة وتحذف الغرفة الفارغة', () => {
    const m = new RoomManager(mockHub().hub);
    const r = m.create(u('p1'), opts);
    m.join(r.code, u('p2'));
    m.leave(r.code, 'p1');
    expect(m.get(r.code)!.hostId).toBe('p2');
    m.leave(r.code, 'p2');
    expect(m.get(r.code)).toBeUndefined();
  });
  it('الطرد للمضيف فقط', () => {
    const { hub, sent } = mockHub();
    const m = new RoomManager(hub);
    const r = m.create(u('p1'), opts);
    m.join(r.code, u('p2'));
    expect(m.kick(r.code, 'p2', 'p1')).toBe('المضيف فقط يمكنه الطرد');
    expect(m.kick(r.code, 'p1', 'p2')).toBeNull();
    expect(sent.some(s => s.event === 'room:kicked' && s.userId === 'p2')).toBe(true);
    expect(m.get(r.code)!.players.length).toBe(1);
  });
  it('البدء اليدوي ينشئ محركاً ويغير الحالة', async () => {
    const m = new RoomManager(mockHub().hub);
    const r = m.create(u('p1'), opts);
    m.join(r.code, u('p2'));
    const err = await m.start(r, 'p1');
    expect(err).toBeNull();
    expect(r.status).toBe('playing');
    expect(r.engine).toBeTruthy();
  });
  it('البدء التلقائي عند اكتمال الغرفة', async () => {
    const m = new RoomManager(mockHub().hub);
    const r = m.create(u('p1'), { ...opts, autoStart: true });
    m.join(r.code, u('p2'));
    await new Promise(res => setTimeout(res, 10));
    expect(r.status).toBe('playing');
  });
  it('المباراة السريعة تملأ غرفة مفتوحة أو تنشئ واحدة', () => {
    const m = new RoomManager(mockHub().hub);
    const r1 = m.quickMatch(u('p1'), 'classic');
    const r2 = m.quickMatch(u('p2'), 'classic');
    expect(r2.code).toBe(r1.code);
    const r3 = m.quickMatch(u('p3'), 'classic');
    expect(r3.code).not.toBe(r1.code);
  });
  it('الغرف العامة فقط تظهر في القائمة', () => {
    const m = new RoomManager(mockHub().hub);
    m.create(u('p1'), opts);
    m.create(u('p2'), { ...opts, isPrivate: true });
    expect(m.findPublic().length).toBe(1);
  });
});

# تصميم قاعدة البيانات (PostgreSQL + Prisma)

## الجداول
- **users**: id, email (unique), username (unique), passwordHash, displayName, avatarUrl, role (USER/ADMIN), bannedAt, banReason, emailVerifiedAt, createdAt, lastSeenAt, privacyJson.
- **sessions**: id, userId, tokenHash (unique), userAgent, ip, createdAt, expiresAt, revokedAt.
- **friendships**: id, requesterId, addresseeId, status (PENDING/ACCEPTED/BLOCKED), createdAt, respondedAt. unique(requesterId, addresseeId).
- **blocks**: id, blockerId, blockedId, createdAt. unique(blockerId, blockedId).
- **reports**: id, reporterId, reportedId, reason, details, status (OPEN/REVIEWED/DISMISSED), createdAt, reviewedById, reviewedAt.
- **matches**: id, roomCode, mode (CLASSIC/YEMENI), rulesJson, playerCount, status (ACTIVE/FINISHED/ABORTED), startedAt, endedAt, winnerId, winReason.
- **match_players**: id, matchId, userId, seat, finalScore, pipsLeft, result (WIN/LOSS/DRAW/QUIT), xpGained. unique(matchId, userId).
- **rounds**: id, matchId, roundNo, winnerId, scoresJson, startedAt, endedAt, endReason (DOMINO/BLOCKED).
- **match_snapshots**: matchId (PK), stateJson, updatedAt — استعادة الجلسة.
- **player_stats**: userId (PK), xp, level, matchesPlayed, wins, losses, draws, winStreak, bestWinStreak, totalPoints, updatedAt.
- **weekly_scores / monthly_scores**: userId, periodStart, points. (للترتيب الأسبوعي/الشهري؛ تُحدّث عند نهاية كل مباراة، وتُصفّر بدورة جديدة عبر periodStart).
- **messages**: id, scope (ROOM/DM), roomCode, senderId, recipientId, body, kind (TEXT/QUICK), createdAt. فهرس على (scope, roomCode, createdAt).
- **admin_events**: id, actorId, action, targetType, targetId, metaJson, createdAt — سجل أحداث الإدارة.
- **app_settings**: key (PK), valueJson — إعدادات أنماط اللعب والمباريات القابلة للتعديل من لوحة الإدارة.

## قواعد
- كل النتائج تُشتق من matches/rounds المسجلة من الخادم فقط.
- player_stats تُحدّث ذرّياً داخل معاملة نهاية المباراة.

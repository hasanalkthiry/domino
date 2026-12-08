-- سجل الجولات (D-07، D-14): البادئ المختار بالقرعة وترتيب الأدوار ونتيجة كل جولة
CREATE TABLE IF NOT EXISTS round_log (
  match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  round_no INT NOT NULL,
  starter_seat INT NOT NULL,
  turn_order JSONB NOT NULL,
  end_reason TEXT,
  winner_side INT,
  points INT NOT NULL DEFAULT 0,
  remaining_pips JSONB NOT NULL,
  scores_after JSONB NOT NULL,
  PRIMARY KEY (match_id, round_no)
);

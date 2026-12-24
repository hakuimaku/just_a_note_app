CREATE TABLE notes(
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  createdAt TEXT NOT NULL,
  updatedAt TEXT,
  deletedAt TEXT,
  archivedAt TEXT,
  isPinned INTEGER NOT NULL DEFAULT 0,
  imagePath TEXT,
  backgroundColor INTEGER,
  isDeleted INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE tags(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  color INTEGER NOT NULL,
  updatedAt TEXT,
  isDeleted INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE note_tags(
  noteId TEXT NOT NULL,
  tagId INTEGER NOT NULL,
  PRIMARY KEY (noteId, tagId),
  FOREIGN KEY (noteId) REFERENCES notes(id) ON DELETE CASCADE,
  FOREIGN KEY (tagId) REFERENCES tags(id) ON DELETE CASCADE
);
CREATE TABLE IF NOT EXISTS todos(
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  dueDate TEXT NOT NULL,
  endDate TEXT NOT NULL,
  startTime TEXT,
  endTime TEXT,
  isDone INTEGER NOT NULL DEFAULT 0,
  completedAt TEXT,
  xpAwarded INTEGER NOT NULL DEFAULT 0,
  createdAt TEXT NOT NULL,
  updatedAt TEXT,
  noteId TEXT REFERENCES notes(id) ON DELETE SET NULL,
  reminderMinutes TEXT NOT NULL DEFAULT '',
  isDeleted INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS todo_progress(
  id INTEGER PRIMARY KEY CHECK (id = 1),
  totalXp INTEGER NOT NULL DEFAULT 0,
  currentStreak INTEGER NOT NULL DEFAULT 0,
  bestStreak INTEGER NOT NULL DEFAULT 0,
  lastCompletedDate TEXT,
  totalCompletedCount INTEGER NOT NULL DEFAULT 0,
  onTimeCompletedCount INTEGER NOT NULL DEFAULT 0,
  updatedAt TEXT
);
CREATE TABLE IF NOT EXISTS todo_achievements(
  id TEXT PRIMARY KEY,
  unlockedAt TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS settings(
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

-- Migration: todos with optional project, start date, and start time
CREATE TABLE Todo (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  description TEXT,
  startDate TEXT,
  startTime TEXT,
  projectId INTEGER REFERENCES Project(id) ON DELETE SET NULL,
  completed INTEGER NOT NULL DEFAULT 0,
  createdAt TEXT NOT NULL
);

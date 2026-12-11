/// Versioned SQLite schema & migration scripts for PhaseCue.
/// Every new installation creates an empty database with zero preloaded exams.
abstract final class DatabaseSchema {
  static const int currentVersion = 3;

  static const List<String> v1Tables = [
    '''
    CREATE TABLE IF NOT EXISTS exams (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      organization TEXT NOT NULL DEFAULT '',
      department TEXT NOT NULL DEFAULT '',
      category TEXT NOT NULL DEFAULT 'Central Govt',
      exam_type TEXT NOT NULL DEFAULT 'Written Examination',
      advt_number TEXT NOT NULL DEFAULT '',
      notification_number TEXT NOT NULL DEFAULT '',
      description TEXT NOT NULL DEFAULT '',
      official_website TEXT NOT NULL DEFAULT '',
      official_notification_ref TEXT NOT NULL DEFAULT '',
      app_start_date TEXT,
      app_last_date TEXT,
      exam_date TEXT,
      reporting_time TEXT NOT NULL DEFAULT '',
      exam_time TEXT NOT NULL DEFAULT '',
      venue TEXT NOT NULL DEFAULT '',
      city TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'upcoming',
      priority TEXT NOT NULL DEFAULT 'medium',
      personal_notes TEXT NOT NULL DEFAULT '',
      custom_fields_json TEXT NOT NULL DEFAULT '{}',
      is_official_date INTEGER NOT NULL DEFAULT 0,
      is_favorite INTEGER NOT NULL DEFAULT 0,
      is_archived INTEGER NOT NULL DEFAULT 0,
      exclude_from_top5 INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS exam_stages (
      id TEXT PRIMARY KEY,
      exam_id TEXT NOT NULL,
      title TEXT NOT NULL,
      stage_order INTEGER NOT NULL DEFAULT 0,
      stage_date TEXT,
      stage_time TEXT NOT NULL DEFAULT '',
      venue TEXT NOT NULL DEFAULT '',
      notes TEXT NOT NULL DEFAULT '',
      is_completed INTEGER NOT NULL DEFAULT 0,
      completed_at TEXT,
      is_official_date INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS exam_resources (
      id TEXT PRIMARY KEY,
      exam_id TEXT NOT NULL,
      stage_id TEXT,
      title TEXT NOT NULL,
      resource_type TEXT NOT NULL DEFAULT 'otherDocument',
      source_provider TEXT NOT NULL DEFAULT 'otherHttps',
      url TEXT NOT NULL DEFAULT '',
      description TEXT NOT NULL DEFAULT '',
      personal_notes TEXT NOT NULL DEFAULT '',
      availability_status TEXT NOT NULL DEFAULT 'onlineLink',
      local_file_path TEXT,
      local_document_id TEXT,
      is_favorite INTEGER NOT NULL DEFAULT 0,
      date_added TEXT NOT NULL,
      FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE,
      FOREIGN KEY (stage_id) REFERENCES exam_stages (id) ON DELETE SET NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS local_documents (
      id TEXT PRIMARY KEY,
      exam_id TEXT NOT NULL,
      stage_id TEXT,
      title TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'otherDocuments',
      file_path TEXT NOT NULL,
      file_name TEXT NOT NULL,
      mime_type TEXT NOT NULL DEFAULT 'application/pdf',
      file_size_bytes INTEGER NOT NULL DEFAULT 0,
      bookmarks_json TEXT NOT NULL DEFAULT '[]',
      notes TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE,
      FOREIGN KEY (stage_id) REFERENCES exam_stages (id) ON DELETE SET NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS reminders (
      id TEXT PRIMARY KEY,
      exam_id TEXT NOT NULL,
      stage_id TEXT,
      title TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'custom',
      scheduled_at TEXT NOT NULL,
      offset_days INTEGER NOT NULL DEFAULT 0,
      is_enabled INTEGER NOT NULL DEFAULT 1,
      is_triggered INTEGER NOT NULL DEFAULT 0,
      notes TEXT NOT NULL DEFAULT '',
      notification_id INTEGER NOT NULL,
      created_at TEXT NOT NULL,
      FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE,
      FOREIGN KEY (stage_id) REFERENCES exam_stages (id) ON DELETE SET NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS notification_history (
      id TEXT PRIMARY KEY,
      reminder_id TEXT,
      exam_id TEXT,
      title TEXT NOT NULL,
      body TEXT NOT NULL DEFAULT '',
      triggered_at TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'scheduled'
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS calendar_events (
      id TEXT PRIMARY KEY,
      exam_id TEXT,
      title TEXT NOT NULL,
      event_type TEXT NOT NULL DEFAULT 'custom',
      event_date TEXT NOT NULL,
      event_time TEXT NOT NULL DEFAULT '',
      color_hex TEXT NOT NULL DEFAULT '#F472B6',
      notes TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS notes (
      id TEXT PRIMARY KEY,
      exam_id TEXT,
      stage_id TEXT,
      title TEXT NOT NULL,
      content TEXT NOT NULL DEFAULT '',
      tags_json TEXT NOT NULL DEFAULT '[]',
      is_pinned INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS study_tasks (
      id TEXT PRIMARY KEY,
      exam_id TEXT,
      stage_id TEXT,
      title TEXT NOT NULL,
      topic TEXT NOT NULL DEFAULT '',
      task_type TEXT NOT NULL DEFAULT 'daily_plan',
      due_date TEXT,
      duration_minutes INTEGER NOT NULL DEFAULT 60,
      is_completed INTEGER NOT NULL DEFAULT 0,
      priority TEXT NOT NULL DEFAULT 'medium',
      created_at TEXT NOT NULL,
      FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS results (
      id TEXT PRIMARY KEY,
      exam_id TEXT NOT NULL,
      stage_id TEXT,
      stage_name TEXT NOT NULL DEFAULT '',
      exam_date TEXT,
      section_scores_json TEXT NOT NULL DEFAULT '[]',
      total_score REAL NOT NULL DEFAULT 0,
      max_score REAL,
      cutoff_score REAL,
      rank_text TEXT NOT NULL DEFAULT '',
      qualification_status TEXT NOT NULL DEFAULT 'awaited',
      merit_status TEXT NOT NULL DEFAULT '',
      notes TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS widget_configs (
      id TEXT PRIMARY KEY,
      widget_type TEXT NOT NULL,
      title TEXT NOT NULL,
      size TEXT NOT NULL DEFAULT 'medium',
      exam_ids_json TEXT NOT NULL DEFAULT '[]',
      theme_mode TEXT NOT NULL DEFAULT 'dark',
      accent_color_hex TEXT NOT NULL DEFAULT '#965CFF',
      countdown_format TEXT NOT NULL DEFAULT 'days',
      layout_style TEXT NOT NULL DEFAULT 'card',
      show_status INTEGER NOT NULL DEFAULT 1,
      show_dates INTEGER NOT NULL DEFAULT 1,
      show_remaining_days INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS exam_history (
      id TEXT PRIMARY KEY,
      exam_id TEXT NOT NULL,
      previous_date TEXT,
      new_date TEXT,
      change_date TEXT NOT NULL,
      reason TEXT NOT NULL DEFAULT '',
      notes TEXT NOT NULL DEFAULT '',
      FOREIGN KEY (exam_id) REFERENCES exams (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS app_settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS backup_metadata (
      id TEXT PRIMARY KEY,
      format TEXT NOT NULL,
      file_name TEXT NOT NULL,
      file_path TEXT NOT NULL,
      exam_count INTEGER NOT NULL DEFAULT 0,
      is_encrypted INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    )
    ''',
  ];

  static const List<String> v2MigrationStatements = [
    '''
    CREATE TABLE IF NOT EXISTS schema_migrations (
      version INTEGER PRIMARY KEY,
      applied_at TEXT NOT NULL,
      notes TEXT NOT NULL DEFAULT ''
    )
    ''',
    'CREATE INDEX IF NOT EXISTS idx_exams_date ON exams (exam_date)',
    'CREATE INDEX IF NOT EXISTS idx_exams_status ON exams (status)',
    'CREATE INDEX IF NOT EXISTS idx_stages_exam ON exam_stages (exam_id, stage_order)',
    'CREATE INDEX IF NOT EXISTS idx_resources_exam ON exam_resources (exam_id)',
    'CREATE INDEX IF NOT EXISTS idx_docs_exam ON local_documents (exam_id)',
    'CREATE INDEX IF NOT EXISTS idx_reminders_exam ON reminders (exam_id)',
    'CREATE INDEX IF NOT EXISTS idx_results_exam ON results (exam_id)',
  ];

  static const List<String> v3MigrationStatements = [
    'CREATE INDEX IF NOT EXISTS idx_resources_stage ON exam_resources (stage_id)',
    'CREATE INDEX IF NOT EXISTS idx_docs_stage ON local_documents (stage_id)',
    'CREATE INDEX IF NOT EXISTS idx_reminders_stage ON reminders (stage_id)',
    'CREATE INDEX IF NOT EXISTS idx_calendar_exam ON calendar_events (exam_id)',
    'CREATE INDEX IF NOT EXISTS idx_notes_exam ON notes (exam_id)',
    'CREATE INDEX IF NOT EXISTS idx_tasks_exam ON study_tasks (exam_id)',
    'CREATE INDEX IF NOT EXISTS idx_history_exam ON exam_history (exam_id)',
    'CREATE INDEX IF NOT EXISTS idx_notif_history_exam ON notification_history (exam_id, triggered_at)',
    'CREATE INDEX IF NOT EXISTS idx_reminders_sched ON reminders (scheduled_at)',
    'CREATE INDEX IF NOT EXISTS idx_calendar_date ON calendar_events (event_date)',
  ];
}

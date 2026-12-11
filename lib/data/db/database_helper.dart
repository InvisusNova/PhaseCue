import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'database_schema.dart';

/// Cross-platform SQLite database helper supporting Android, iOS, macOS,
/// Windows, Linux, and isolated test / demo databases.
class DatabaseHelper {
  DatabaseHelper({this.customPath, this.inMemory = false});

  final String? customPath;
  final bool inMemory;
  Database? _database;
  Future<Database>? _opening;

  static bool _ffiInitialized = false;

  static void ensureInitializedForDesktopOrTest() {
    if (_ffiInitialized) return;
    if (kIsWeb) return;
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _ffiInitialized = true;
  }

  /// Explicit initializer for unit and widget tests on desktop OS.
  static void initializeForTests({bool noIsolate = false}) {
    if (_ffiInitialized) return;
    sqfliteFfiInit();
    databaseFactory =
        noIsolate ? databaseFactoryFfiNoIsolate : databaseFactoryFfi;
    _ffiInitialized = true;
  }

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    final inFlight = _opening;
    if (inFlight != null) {
      return inFlight;
    }
    final opening = _open();
    _opening = opening;
    try {
      final db = await opening;
      _database = db;
      return db;
    } finally {
      if (identical(_opening, opening)) {
        _opening = null;
      }
    }
  }

  Future<Database> _open() async {
    ensureInitializedForDesktopOrTest();

    final String dbPath;
    if (inMemory) {
      dbPath = inMemoryDatabasePath;
    } else if (customPath != null) {
      dbPath = customPath!;
    } else {
      final dir = await getApplicationSupportDirectory();
      await dir.create(recursive: true);
      dbPath = p.join(dir.path, 'phasecue.db');
    }

    return openDatabase(
      dbPath,
      version: DatabaseSchema.currentVersion,
      singleInstance: !inMemory,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        for (final ddl in DatabaseSchema.v1Tables) {
          await db.execute(ddl);
        }
        for (final stmt in DatabaseSchema.v2MigrationStatements) {
          await db.execute(stmt);
        }
        for (final stmt in DatabaseSchema.v3MigrationStatements) {
          await db.execute(stmt);
        }
        await db.insert(
          'schema_migrations',
          {
            'version': version,
            'applied_at': DateTime.now().toIso8601String(),
            'notes': 'Initial database schema v$version',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          for (final stmt in DatabaseSchema.v2MigrationStatements) {
            await db.execute(stmt);
          }
          await db.insert(
            'schema_migrations',
            {
              'version': 2,
              'applied_at': DateTime.now().toIso8601String(),
              'notes':
                  'Migrated schema from v$oldVersion to v2 (indexes + migration audit)',
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        if (oldVersion < 3) {
          for (final stmt in DatabaseSchema.v3MigrationStatements) {
            await db.execute(stmt);
          }
          await db.insert(
            'schema_migrations',
            {
              'version': 3,
              'applied_at': DateTime.now().toIso8601String(),
              'notes':
                  'Migrated schema from v$oldVersion to v3 (FK and sort indexes)',
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      },
    );
  }

  Future<void> close() async {
    final inFlight = _opening;
    if (inFlight != null) {
      try {
        await inFlight;
      } catch (_) {}
    }
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}

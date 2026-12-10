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
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _open();
    return _database!;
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
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.transaction((txn) async {
          for (final ddl in DatabaseSchema.v1Tables) {
            await txn.execute(ddl);
          }
          for (final stmt in DatabaseSchema.v2MigrationStatements) {
            await txn.execute(stmt);
          }
          await txn.insert(
            'schema_migrations',
            {
              'version': version,
              'applied_at': DateTime.now().toIso8601String(),
              'notes': 'Initial database schema v$version',
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        });
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await db.transaction((txn) async {
          if (oldVersion < 2) {
            for (final stmt in DatabaseSchema.v2MigrationStatements) {
              await txn.execute(stmt);
            }
            await txn.insert(
              'schema_migrations',
              {
                'version': 2,
                'applied_at': DateTime.now().toIso8601String(),
                'notes': 'Migrated schema from v$oldVersion to v2 (indexes + migration audit)',
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        });
      },
    );
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}

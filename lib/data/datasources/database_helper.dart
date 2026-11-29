import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static const _dbName = 'sudoku_nova.db';
  // v2: per-game detail columns (mode, hints, XP, boards).
  static const _dbVersion = 2;

  static const _tableGameHistory = 'game_history';

  // Singleton
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _database;
  Future<Database>? _initFuture;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _initFuture ??= _initDatabase();
    _database = await _initFuture!;
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Columns added in v2. Nullable, so games saved before the update keep
  /// working — they just have no board to show.
  static const _v2Columns = {
    'mode': 'TEXT',
    'hints_used': 'INTEGER',
    'xp': 'INTEGER',
    'puzzle': 'TEXT',
    'solution': 'TEXT',
    'final_grid': 'TEXT',
  };

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableGameHistory (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        difficulty TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        won INTEGER NOT NULL,
        mistakes INTEGER NOT NULL,
        completed_at TEXT NOT NULL
      )
    ''');
    await _addV2Columns(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _addV2Columns(db);
  }

  Future<void> _addV2Columns(Database db) async {
    for (final e in _v2Columns.entries) {
      await db.execute(
        'ALTER TABLE $_tableGameHistory ADD COLUMN ${e.key} ${e.value}',
      );
    }
  }
}

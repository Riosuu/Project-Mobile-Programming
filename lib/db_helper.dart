import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('undian_hadiah.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 2, onCreate: _createDB, onUpgrade: _onUpgrade);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Rename old tables and create new
      await db.execute('ALTER TABLE salad RENAME TO prizes_old');
      // Create new tables (will be done in onCreate but since upgrade, call manually if needed)
    }
  }

  Future _createDB(Database db, int version) async {
    // 1. Tabel Users
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL,
        password TEXT NOT NULL
      )
    ''');

    // 2. Tabel Prizes
    await db.execute('''
      CREATE TABLE prizes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        imagePath TEXT,
        sponsor TEXT,
        value REAL NOT NULL
      )
    ''');

    // 3. Tabel Participants
    await db.execute('''
      CREATE TABLE participants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT,
        entries INTEGER DEFAULT 1
      )
    ''');

    // 4. Tabel Draw Results
    await db.execute('''
      CREATE TABLE draw_results (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        drawId TEXT NOT NULL,
        prizeId INTEGER NOT NULL,
        winnerId INTEGER NOT NULL,
        drawDate TEXT NOT NULL,
        FOREIGN KEY (prizeId) REFERENCES prizes (id),
        FOREIGN KEY (winnerId) REFERENCES participants (id)
      )
    ''');

    // Insert Akun Default (Admin)
    await db.insert('users', {'username': 'admin', 'password': '123'});
  }

// --- CRUD for Prizes ---

  // Create Prize
  Future<int> createPrize(Prize prize) async {
    final db = await instance.database;
    return await db.insert('prizes', prize.toMap());
  }

  // Read All Prizes
  Future<List<Prize>> readAllPrizes() async {
    final db = await instance.database;
    final result = await db.query('prizes');
    return result.map((json) => Prize.fromMap(json)).toList();
  }

  // Update Prize
  Future<int> updatePrize(Prize prize) async {
    final db = await instance.database;
    return db.update(
      'prizes',
      prize.toMap(),
      where: 'id = ?',
      whereArgs: [prize.id],
    );
  }

  // Delete Prize
  Future<int> deletePrize(int id) async {
    final db = await instance.database;
    return await db.delete(
      'prizes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Participants ---

  Future<int> createParticipant(Participant participant) async {
    final db = await instance.database;
    return await db.insert('participants', participant.toMap());
  }

  Future<List<Participant>> readAllParticipants() async {
    final db = await instance.database;
    final result = await db.query('participants');
    return result.map((json) => Participant.fromMap(json)).toList();
  }

  Future<List<Participant>> getParticipantsForPrize(int prizeId) async {
    final db = await instance.database;
    final results = await db.rawQuery('''
      SELECT p.* FROM participants p
      JOIN draw_results dr ON p.id = dr.winnerId 
      WHERE dr.prizeId = ?
    ''', [prizeId]);
    return results.map((json) => Participant.fromMap(json)).toList();
  }

  // --- Draw Results ---

  Future<int> saveDrawResult(DrawResult result) async {
    final db = await instance.database;
    return await db.insert('draw_results', result.toMap());
  }

  Future<List<DrawResult>> readAllDrawResults() async {
    final db = await instance.database;
    final result = await db.query('draw_results', orderBy: 'drawDate DESC');
    return result.map((json) => DrawResult.fromMap(json)).toList();
  }

  // --- Login Method ---
  Future<bool> login(String user, String pass) async {
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [user, pass],
    );
    return result.isNotEmpty;
  }
}
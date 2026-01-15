import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('dd_kitchen.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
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

    // 2. Tabel Salad
    await db.execute('''
      CREATE TABLE salad (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        name TEXT NOT NULL,
        harga INTEGER NOT NULL,
        stok INTEGER NOT NULL,
        deskripsi TEXT NOT NULL
      )
    ''');

    // Insert Akun Default (Admin)
    await db.insert('users', {'username': 'admin', 'password': '123'});
  }

  // --- CRUD Method ---

  // Create
  Future<int> createSalad(Salad salad) async {
    final db = await instance.database;
    return await db.insert('salad', salad.toMap());
  }

  // Read All
  Future<List<Salad>> readAllSalad() async {
    final db = await instance.database;
    final result = await db.query('salad');
    return result.map((json) => Salad.fromMap(json)).toList();
  }

  // Update
  Future<int> updateSalad(Salad salad) async {
    final db = await instance.database;
    return db.update(
      'salad',
      salad.toMap(),
      where: 'id = ?',
      whereArgs: [salad.id],
    );
  }

  // Delete
  Future<int> deleteSalad(int id) async {
    final db = await instance.database;
    return await db.delete(
      'salad',
      where: 'id = ?',
      whereArgs: [id],
    );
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
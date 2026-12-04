import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../constants/schedule_constants.dart';

class DatabaseHelper {
  // Singleton instance
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('class_scheduling.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 2,
      onConfigure: _onConfigure,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  // Runs when an existing database file is older than the current version.
  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Sections now belong to a department (null = not assigned yet).
      await db.execute('ALTER TABLE sections ADD COLUMN department TEXT');
      // Days are now stored as full names (Monday, Tuesday, ...).
      for (final entry in ScheduleConstants.legacyDays.entries) {
        await db.update(
          'schedules',
          {'day': entry.value},
          where: 'day = ?',
          whereArgs: [entry.key],
        );
      }
    }
  }

  // Enable Foreign Key constraints in SQLite
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  //Creating the tables
  Future<void> _createDB(Database db, int version) async {
    // 1. Users Table
    await db.execute('''
      CREATE TABLE users (
        user_id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'Admin'
      )
    ''');

    //Table for the instructor data
    await db.execute('''
      CREATE TABLE instructors (
        instructor_id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        department TEXT NOT NULL,
        availability TEXT
      )
    ''');

    //Table for the subject data
    await db.execute('''
      CREATE TABLE subjects (
        subject_code TEXT PRIMARY KEY,
        subject_name TEXT NOT NULL,
        units INTEGER NOT NULL,
        department TEXT NOT NULL,
        description TEXT
      )
    ''');

    //Table for the rooms
    await db.execute('''
      CREATE TABLE rooms (
        room_id INTEGER PRIMARY KEY AUTOINCREMENT,
        room_name TEXT NOT NULL UNIQUE,
        capacity INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'Available',
        location TEXT NOT NULL
      )
    ''');

    //Table for the sections
    await db.execute('''
      CREATE TABLE sections (
        section_id INTEGER PRIMARY KEY AUTOINCREMENT,
        section_name TEXT NOT NULL UNIQUE,
        grade_level TEXT NOT NULL,
        department TEXT
      )
    ''');

    //Table for the schedules
    await db.execute('''
      CREATE TABLE schedules (
        schedule_id INTEGER PRIMARY KEY AUTOINCREMENT,
        subject_code TEXT NOT NULL,
        instructor_id INTEGER NOT NULL,
        room_id INTEGER NOT NULL,
        section_id INTEGER NOT NULL,
        day TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        semester TEXT NOT NULL,
        school_year TEXT NOT NULL,
        FOREIGN KEY (subject_code) REFERENCES subjects (subject_code) ON DELETE CASCADE,
        FOREIGN KEY (instructor_id) REFERENCES instructors (instructor_id) ON DELETE CASCADE,
        FOREIGN KEY (room_id) REFERENCES rooms (room_id) ON DELETE CASCADE,
        FOREIGN KEY (section_id) REFERENCES sections (section_id) ON DELETE CASCADE
      )
    ''');

    // instructor to subject junction table
    await db.execute('''
      CREATE TABLE instructor_subjects (
        instructor_id INTEGER NOT NULL,
        subject_code TEXT NOT NULL,
        PRIMARY KEY (instructor_id, subject_code),
        FOREIGN KEY (instructor_id) REFERENCES instructors (instructor_id) ON DELETE CASCADE,
        FOREIGN KEY (subject_code) REFERENCES subjects (subject_code) ON DELETE CASCADE
      )
    ''');
    final defaultPasswordHash = sha256.convert(utf8.encode('admin123')).toString();

    await db.insert('users', {
      'username': 'admin',
      'password': defaultPasswordHash,
      'role': 'Admin',
    });
  } 

  Future<void> close() async {
    final db = await instance.database;
    await db.close();
    _database = null;
  }
}

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/clinic_models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  final _secureStorage = const FlutterSecureStorage();
  static const _pinKey = 'clinic_app_pin_hash';

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('pediatric_clinic.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE patients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fullName TEXT NOT NULL,
        birthDate TEXT NOT NULL,
        gender TEXT NOT NULL,
        address TEXT NOT NULL,
        phone TEXT NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE visits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patientId INTEGER NOT NULL,
        visitDate TEXT NOT NULL,
        weightKg REAL,
        heightCm REAL,
        headCircumferenceCm REAL,
        diagnosis TEXT NOT NULL,
        labResults TEXT,
        radiologyNotes TEXT,
        treatment TEXT NOT NULL,
        followUpDate TEXT,
        imagePaths TEXT,
        FOREIGN KEY (patientId) REFERENCES patients (id) ON DELETE CASCADE
      )
    ''');
  }

  // --- إدارة كلمة السر المشفرة ---
  String _hashPin(String pin) {
    return sha256.convert(utf8.encode(pin)).toString();
  }

  Future<bool> hasPinSet() async {
    final savedHash = await _secureStorage.read(key: _pinKey);
    return savedHash != null && savedHash.isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    await _secureStorage.write(key: _pinKey, value: _hashPin(pin));
  }

  Future<bool> verifyPin(String pin) async {
    final savedHash = await _secureStorage.read(key: _pinKey);
    if (savedHash == null) return true;
    return savedHash == _hashPin(pin);
  }

  Future<void> clearPin() async {
    await _secureStorage.delete(key: _pinKey);
  }

  // --- عمليات المرضى ---
  Future<int> insertPatient(Patient patient) async {
    final db = await instance.database;
    return await db.insert('patients', patient.toMap());
  }

  Future<List<Patient>> searchPatients(String query) async {
    final db = await instance.database;
    if (query.trim().isEmpty) {
      final result = await db.query('patients', orderBy: 'id DESC');
      return result.map((e) => Patient.fromMap(e)).toList();
    }
    final result = await db.query(
      'patients',
      where: 'fullName LIKE ? OR phone LIKE ? OR address LIKE ?',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
      orderBy: 'id DESC',
    );
    return result.map((e) => Patient.fromMap(e)).toList();
  }

  // --- عمليات الزيارات الطبية ---
  Future<int> insertVisit(MedicalVisit visit) async {
    final db = await instance.database;
    return await db.insert('visits', visit.toMap());
  }

  Future<List<MedicalVisit>> getVisitsForPatient(int patientId) async {
    final db = await instance.database;
    final result = await db.query(
      'visits',
      where: 'patientId = ?',
      whereArgs: [patientId],
      orderBy: 'id DESC',
    );
    return result.map((e) => MedicalVisit.fromMap(e)).toList();
  }

  Future<List<MedicalVisit>> getVisitsByFollowUpDate(String dateStr) async {
    final db = await instance.database;
    final result = await db.query(
      'visits',
      where: 'followUpDate LIKE ?',
      whereArgs: ['$dateStr%'],
      orderBy: 'id DESC',
    );
    return result.map((e) => MedicalVisit.fromMap(e)).toList();
  }
}

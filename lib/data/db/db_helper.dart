import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DBHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    // Where the DB should live on the device
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = join(dir.path, 'campus_navigation1.db');

    // Copy from assets if it doesn't exist yet
    final exists = await File(dbPath).exists();
    if (!exists) {
      final data = await rootBundle.load('assets/db/campus_navigation1.db');
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await File(dbPath).writeAsBytes(bytes, flush: true);
    }

    // Open the copied DB
    return openDatabase(dbPath, readOnly: true);
  }
}

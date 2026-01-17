import 'package:yorku_campus_navigator/data/db/db_helper.dart';
import 'package:yorku_campus_navigator/repo/building.dart';

class BuildingsRepo {
  Future<List<Building>> getAllBuildings() async {
    final db = await DBHelper.database;
    final rows = await db.query(
      'york_buildings',
      columns: ['field1', 'field8', 'field14', 'field13'],
      where: '''
      field14 IS NOT NULL
      AND field13 IS NOT NULL
      AND field8 IS NOT NULL
      AND field1 != '@id'
      AND field8 != 'name'
      ''',
      orderBy: 'field8 COLLATE NOCASE',
    );




    return rows.map((r) => Building.fromMap(r)).toList();
  }

  Future<List<Building>> searchBuildings(String q) async {
    final db = await DBHelper.database;
    final rows = await db.query(
      'york_buildings',
      columns: ['field1', 'field8', 'field14', 'field13'],
      where: '''
      field8 LIKE ?
      AND field14 IS NOT NULL
      AND field13 IS NOT NULL
      AND field1 != '@id'
      AND field8 != 'name'
      ''',
      whereArgs: ['%$q%'],
      orderBy: 'field8 COLLATE NOCASE',
    );


    return rows.map((r) => Building.fromMap(r)).toList();
  }
}

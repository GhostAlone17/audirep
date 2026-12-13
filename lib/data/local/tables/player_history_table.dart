import 'package:drift/drift.dart';

class PlayerHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get audioId => text()();
  IntColumn get positionMs => integer()();
  DateTimeColumn get savedAt => dateTime()();
}

import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/instructor_model.dart';
import '../models/room_model.dart';
import '../models/section_model.dart';
import '../models/subject_model.dart';

class ResourceService {
  static final ResourceService instance = ResourceService._init();
  ResourceService._init();

  //-------Source code for the CRUD operations on the subjects
  Future<List<SubjectModel>> getSubjects() async {
    final db = await DatabaseHelper.instance.database;
    final maps = await db.query('subjects', orderBy: 'subject_code ASC');
    return maps.map((m) => SubjectModel.fromMap(m)).toList();
  }
  
  //Adding subject
  Future<void> insertSubject(SubjectModel subject) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert(
      'subjects',
      subject.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  //Updating subject
  Future<void> updateSubject(SubjectModel subject) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'subjects',
      subject.toMap(),
      where: 'subject_code = ?',
      whereArgs: [subject.subjectCode],
    );
  }

  //Deleting Subject
  Future<void> deleteSubject(String subjectCode) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      'subjects',
      where: 'subject_code = ?',
      whereArgs: [subjectCode],
    );
  }

  //-------Source code for the CRUD operations on the rooms
  Future<List<RoomModel>> getRooms() async {
    final db = await DatabaseHelper.instance.database;
    final maps = await db.query('rooms', orderBy: 'room_name ASC');
    return maps.map((m) => RoomModel.fromMap(m)).toList();
  }

//Adding rooms
  Future<void> insertRoom(RoomModel room) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert(
      'rooms',
      room.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

//Updating rooms
  Future<void> updateRoom(RoomModel room) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'rooms',
      room.toMap(),
      where: 'room_id = ?',
      whereArgs: [room.roomId],
    );
  }

//Deleting rooms
  Future<void> deleteRoom(int roomId) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      'rooms',
      where: 'room_id = ?',
      whereArgs: [roomId],
    );
  }

//-------Source code for the CRUD operations on the instructors
  Future<List<InstructorModel>> getInstructors() async {
    final db = await DatabaseHelper.instance.database;
    final maps = await db.query('instructors', orderBy: 'name ASC');

    final List<InstructorModel> instructors = [];
    for(final map in maps) {
      final id = map['instructor_id'] as int;
      final subjectRows = await db.query(
        'instructor_subjects',
        columns: ['subject_code'],
        where: 'instructor_id = ?',
        whereArgs: [id],
      );
      final codes = 
        subjectRows.map((r) => r['subject_code'] as String).toList();
      instructors.add(
        InstructorModel.fromMap(map, teachableSubjectCodes: codes),
      );
    }
    return instructors;
  }

//Adding instructor
  Future<void> insertInstructor(InstructorModel instructor) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async{
      final id = await txn.insert('instructors', instructor.toMap());
      for (final code in instructor.teachableSubjectCodes) {
        await txn.insert('instructor_subjects', {
          'instructor_id': id,
          'subject_code': code,
        });
      }
    });
  }

//Updating instructor
  Future<void> updateInstructor(InstructorModel instructor) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async{
      await txn.update(
        'instructors',
        instructor.toMap(),
        where: 'instructor_id = ?',
        whereArgs: [instructor.instructorId],
      );
      await txn.delete(
        'instructor_subjects',
        where: 'instructor_id = ?',
        whereArgs: [instructor.instructorId],
      );
      for (final code in instructor.teachableSubjectCodes) {
        await txn.insert('instructor_subjects', {
          'instructor_id': instructor.instructorId,
          'subject_code': code,
        });
      }
    });
  }

//Deleting instructor
  Future<void> deleteInstructor(int instructorId) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      'instructors',
      where: 'instructor_id = ?',
      whereArgs: [instructorId],
    );
  }

//-------Counts how many schedules reference a record (used by delete confirmations)
  Future<int> countSchedules({
    String? subjectCode,
    int? instructorId,
    int? roomId,
    int? sectionId,
  }) async {
    final db = await DatabaseHelper.instance.database;
    String column;
    dynamic value;
    if (subjectCode != null) {
      column = 'subject_code';
      value = subjectCode;
    } else if (instructorId != null) {
      column = 'instructor_id';
      value = instructorId;
    } else if (roomId != null) {
      column = 'room_id';
      value = roomId;
    } else if (sectionId != null) {
      column = 'section_id';
      value = sectionId;
    } else {
      return 0;
    }
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM schedules WHERE $column = ?',
      [value],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

//-------Source code for the CRUD operations on the sections
//Get section list
  Future<List<SectionModel>> getSections() async {
    final db = await DatabaseHelper.instance.database;
    final maps = await db.query('sections', orderBy: 'section_name ASC');
    return maps.map((m) => SectionModel.fromMap(m)).toList();
  }

//Adding Section
  Future<void> insertSection(SectionModel section) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert(
      'sections',
      section.toMap(),
      conflictAlgorithm:  ConflictAlgorithm.abort,
    );
  }

//Updating Section
  Future<void> updateSection(SectionModel section) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'sections',
      section.toMap(),
      where: 'section_id = ?',
      whereArgs:  [section.sectionId],
    );
  }

//Deleting Section
  Future<void> deleteSection(int sectionId) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      'sections',
      where: 'section_id = ?',
      whereArgs: [sectionId],
    );
  }
}

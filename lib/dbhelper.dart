
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'dart:convert';

class DBHelper{
  DBHelper._();

  static final DBHelper getInstance = DBHelper._();
  static final String tableNote = "note";
  static final String columnNoteSNO = "sno";
  static final String columnNoteTITLE = "title";
  static final String columnNoteDESC = "desc";
  static final String columnNoteStatus = "status";
  static final String columnNoteCategory = "category";
  static final String columnNotePosition = "position";
  static const String columnReminderTime = "reminder_time";
  static const String columnReminderOn = "reminder_on";
  static const String columnImagePath = "imagePath";

  Database? myDB;

  Future<Database> getDB() async {

    myDB ??= await openDB();
    return myDB!;   //ye wala statement aur nechy wala program aik jaisa perform krne wale hain

    // if(myDB!=null){
    //   return myDB!;
    // }
    // else{
    //   myDB = await openDB();
    //   return myDB!;
    // }

  }

  Future<Database> openDB() async {
    Directory appDirectory = await getApplicationDocumentsDirectory();
    String dbPath = join(appDirectory.path, "noteDB.db");

    return await openDatabase(
      dbPath,
      version: 7,
      onCreate: (db, version) async {
        await db.execute('''
        CREATE TABLE $tableNote (
          $columnNoteSNO INTEGER PRIMARY KEY AUTOINCREMENT,
          $columnNoteTITLE TEXT,
          $columnNoteDESC TEXT,
          $columnNoteStatus INTEGER,
          $columnNoteCategory TEXT,
          $columnNotePosition INTEGER,
          $columnReminderTime TEXT,
          $columnReminderOn INTEGER,
          $columnImagePath TEXT
        )
      ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 7) {
          try { await db.execute("ALTER TABLE $tableNote ADD COLUMN $columnImagePath TEXT"); } catch(_) {}
          try { await db.execute("ALTER TABLE $tableNote ADD COLUMN $columnReminderTime TEXT"); } catch(_) {}
          try { await db.execute("ALTER TABLE $tableNote ADD COLUMN $columnReminderOn INTEGER"); } catch(_) {}
        }
      },
    );
  }


  //all queries

//insertion
  Future<bool> addNotes({required String mTitle, required String mDesc, required String category, required int position, required String reminder_time, required int reminder_on, List<String>? imagePaths,})async{
    var db = await getDB();

    int rowsEffected = await db.insert(tableNote, {
      columnNoteTITLE : mTitle,
      columnNoteDESC : mDesc,
      columnNoteStatus : 0,
      columnNoteCategory: category,
      columnNotePosition: position,
      columnReminderTime : reminder_time,
      columnReminderOn : reminder_on,
      columnImagePath: imagePaths == null ? null : jsonEncode(imagePaths),
    });

    return rowsEffected>0;

  }


  //getData
  //reading all data
  Future<List<Map<String , dynamic>>> getAllNotes() async {
    var db = await getDB();

    List<Map<String, dynamic>> mData= await db.query(
      tableNote,
      orderBy: "$columnNotePosition ASC",
    );

    return mData;
  }

//update function
  Future<bool> updateDB({required String upTitle , required String upDesc , required int SNO ,required String selectedCategory ,required String reminder_time, required int reminder_on ,List<String>? imagePaths,})async{
    var db = await getDB();
    int rowsEffected = await db.update(tableNote, {
      columnNoteTITLE: upTitle,
      columnNoteDESC:upDesc,
      columnNoteCategory: selectedCategory,
      columnReminderTime: reminder_time,
      columnReminderOn: reminder_on,
      columnImagePath: imagePaths == null ? null : jsonEncode(imagePaths),
    },where: "$columnNoteSNO = $SNO");

    return rowsEffected>0;
  }

  Future<bool> deleteNote({required int SNO})async{
    var db = await getDB();
    int rowsEffected = await db.delete(tableNote,where: "$columnNoteSNO = ?", whereArgs: [SNO]);
    return rowsEffected>0;
  }



  Future<List<Map<String, dynamic>>> searchNotes({
    required String keyword,
  }) async {

    var db = await getDB();

    return await db.query(
      tableNote,
      where: "$columnNoteTITLE LIKE ?",
      whereArgs: ['%$keyword%'],
    );
  }
//-------------------------------------->>>>>>>>>>>> status
  Future<bool> updateTaskStatus({
    required int sno,
    required int status,
  }) async {
    var db = await getDB();
    int rowsEffected =
    await db.update(
      tableNote,
      {
        columnNoteStatus: status,
      },
      where: "$columnNoteSNO = ?",
      whereArgs: [sno],
    );
    return rowsEffected > 0;
  }

  Future<void> updateReminder({
    required int sno,
    required String? time,
    required int isOn,
  }) async {

    final db = await getDB();

    await db.update(
      tableNote,
      {
        columnReminderTime: time, // Quotes ("") aur $ hata diye, direct variable use kiya
        columnReminderOn: isOn,   // Taake exact database column match ho
      },
      where: "$columnNoteSNO = ?",
      whereArgs: [sno],
    );
  }


  Future<void> cancelReminder(int sno) async {

    final db = await getDB();

    await db.update(
        tableNote,
        {
          "$columnReminderTime": null,
          "$columnReminderOn": 0,
        },
        where: "$columnNoteSNO = ?",
        whereArgs: [sno]);

  }

}



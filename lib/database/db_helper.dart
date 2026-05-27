import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:todo/models/task.dart';

/*
The package sqflite : https://pub.dev/packages/sqflite
This file contains : initializing database and make CRUD Operations on it
why path? to know where the database is stored in the device

 */

class DBHelper {
  Database? _db;

  Future<Database> get getDB async {
    //IF the database is already opened return it, else open it and return it
    if (_db != null) {
      return _db!;
    }
    _db = await initDB();
    return _db!; // ! = I am sure it's not null
  }

  //Initialize database
  Future<Database> initDB() async {
    String path = join(await getDatabasesPath(), 'todo.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
                CREATE TABLE tasks(
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    title TEXT,
                    note TEXT,
                    isCompleted INTEGER,
                    date TEXT,
                    startTime TEXT,
                    endTime TEXT,
                    color INTEGER,
                    remind INTEGER,
                    repeat TEXT
                )
            ''');
      },
    );
  }

  //Create
  Future<int> addTask({required Task task}) async {
    final dbClient = await getDB;
    return await dbClient.insert('tasks', task.toJson());
  }

  //Read
  Future<List<Task>> getTasks() async {
    //Call the getter of the database to get the database instance
    final dbClient = await getDB;
    final List<Map<String, dynamic>> tasksMap = await dbClient.query('tasks');
    return List.generate(
      tasksMap.length,
      (index) => Task.fromJson(tasksMap[index]),
    );
  }

  //Mark Task Completed
  Future<int> markTaskCompleted(int id) async {
    final dbClient = await getDB;
    return await dbClient.rawUpdate(
      '''
      UPDATE tasks 
      SET isCompleted = ? 
      WHERE id = ?
    ''',
      [1, id],
    );
  }

  //Update Task Date
  Future<int> updateTaskDate(int id, String newDate) async {
    final dbClient = await getDB;
    return await dbClient.rawUpdate(
      '''
      UPDATE tasks 
      SET date = ? 
      WHERE id = ?
    ''',
      [newDate, id],
    );
  }

  //Delete Task
  Future<int> deleteTask(int id) async {
    final dbClient = await getDB;
    return await dbClient.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }
}

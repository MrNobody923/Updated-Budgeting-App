import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'savings_app_v12.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        date TEXT,
        amount REAL,
        isExpense INTEGER,
        category TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE goals(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        targetAmount REAL,
        currentAmount REAL,
        colorValue INTEGER,
        date TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE savings(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        balance REAL,
        interestRate REAL,
        lastDescription TEXT,
        date TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE bills(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        dueDate TEXT,
        amount REAL,
        isPaid INTEGER,
        date TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE investments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        amount REAL,
        type TEXT,
        date TEXT
      )
    ''');
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('goals');
    await db.delete('savings');
    await db.delete('bills');
    await db.delete('investments');
  }

  Future<int> insertTransaction(Map<String, dynamic> row) async {
    final db = await database;
    return await db.insert('transactions', row);
  }

  Future<int> insertGoal(Map<String, dynamic> row) async {
    final db = await database;
    row['date'] = row['date'] ?? DateTime.now().toString();
    return await db.insert('goals', row);
  }

  Future<int> insertSaving(Map<String, dynamic> row) async {
    final db = await database;
    row['date'] = row['date'] ?? DateTime.now().toString();
    return await db.insert('savings', row);
  }

  Future<int> insertBill(Map<String, dynamic> row) async {
    final db = await database;
    row['date'] = row['date'] ?? DateTime.now().toString();
    return await db.insert('bills', row);
  }

  Future<int> insertInvestment(Map<String, dynamic> row) async {
    final db = await database;
    row['date'] = row['date'] ?? DateTime.now().toString();
    return await db.insert('investments', row);
  }

  Future<List<Map<String, dynamic>>> queryAllTransactions() async {
    final db = await database;
    return await db.query('transactions', orderBy: 'id DESC');
  }

  Future<List<Map<String, dynamic>>> queryAllGoals() async {
    final db = await database;
    return await db.query('goals', orderBy: 'id DESC');
  }

  Future<List<Map<String, dynamic>>> queryAllSavings() async {
    final db = await database;
    return await db.query('savings', orderBy: 'id DESC');
  }

  Future<List<Map<String, dynamic>>> queryAllBills() async {
    final db = await database;
    return await db.query('bills', orderBy: 'id DESC');
  }

  Future<List<Map<String, dynamic>>> queryAllInvestments() async {
    final db = await database;
    return await db.query('investments', orderBy: 'id DESC');
  }

  Future<int> updateSavingBalance(int id, double amount, String description) async {
    final db = await database;
    return await db.rawUpdate(
      'UPDATE savings SET balance = balance + ?, lastDescription = ?, date = ? WHERE id = ?',
      [amount, description, DateTime.now().toString(), id]
    );
  }

  Future<List<Map<String, dynamic>>> getAllActivities() async {
    final db = await database;
    
    final List<Map<String, dynamic>> results = await db.rawQuery('''
      SELECT title, amount, date, isExpense, 'Transaction' as activityType FROM transactions
      UNION ALL
      SELECT title, targetAmount as amount, date, 0 as isExpense, 'Goal Created' as activityType FROM goals
      UNION ALL
      SELECT name as title, balance as amount, date, 0 as isExpense, 'Savings' as activityType FROM savings
      UNION ALL
      SELECT title, amount, date, 1 as isExpense, 'Bill' as activityType FROM bills
      UNION ALL
      SELECT title, amount, date, 1 as isExpense, 'Investment' as activityType FROM investments
      ORDER BY date DESC
    ''');
    
    return results;
  }

  Future<double> getTotalBalance() async {
    try {
      final db = await database;
      var transResult = await db.rawQuery('SELECT SUM(CASE WHEN isExpense = 0 THEN amount ELSE -amount END) as total FROM transactions');
      double transTotal = (transResult.first['total'] as num?)?.toDouble() ?? 0.0;
      
      return transTotal;
    } catch (e) {
      return 0.0;
    }
  }

  Future<Map<String, double>> getSummaryData() async {
    try {
      final db = await database;
      
      var transTotalRes = await db.rawQuery('SELECT SUM(CASE WHEN isExpense = 0 THEN amount ELSE -amount END) as total FROM transactions');
      double wallet = (transTotalRes.first['total'] as num?)?.toDouble() ?? 0.0;

      var savingsRes = await db.rawQuery('SELECT SUM(balance) as total FROM savings');
      double savings = (savingsRes.first['total'] as num?)?.toDouble() ?? 0.0;
      
      var investRes = await db.rawQuery('SELECT SUM(amount) as total FROM investments');
      double investments = (investRes.first['total'] as num?)?.toDouble() ?? 0.0;
      
      var transExpenseRes = await db.rawQuery('SELECT SUM(amount) as total FROM transactions WHERE isExpense = 1');
      double transExpenses = (transExpenseRes.first['total'] as num?)?.toDouble() ?? 0.0;

      var billsRes = await db.rawQuery('SELECT SUM(amount) as total FROM bills');
      double billsTotal = (billsRes.first['total'] as num?)?.toDouble() ?? 0.0;

      double totalExpenses = transExpenses + billsTotal;

      return {
        'Balance': wallet > 0 ? wallet : 0.0,
        'Savings': savings,
        'Investments': investments,
        'Expenses': totalExpenses,
      };
    } catch (e) {
      return {
        'Balance': 0.0,
        'Savings': 0.0,
        'Investments': 0.0,
        'Expenses': 0.0,
      };
    }
  }
}

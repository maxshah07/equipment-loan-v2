import 'dart:io';

import 'package:equipment_loan_v1_starter_app/json_functions/json_load_save.dart';
import 'package:equipment_loan_v1_starter_app/model/borrower.dart';
import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

class LoanDatabase {
  static Future<void> init() async {
    Directory directory = await getApplicationDocumentsDirectory();
    Hive.init(directory.path);

    await Hive.openBox<Map>('borrowers');
    await Hive.openBox<Map>('activeLoans');
    await Hive.openBox<bool>('settings');
    await Hive.openBox<Map>('unresolvedLoans');
  }

  static Future<void> saveBorrower(Borrower borrower) async {
    final box = Hive.box<Map>('borrowers');

    await box.put(borrower.userId, borrower.toMap());
  }

  static Future<void> saveLoan(Loan loan) async {
    final box = Hive.box<Map>('activeLoans');

    await box.put(loan.loanId, loan.toJson());
  }

  static Future<void> saveUnresolvedLoan(Loan loan) async {
    final box = Hive.box<Map>('unresolvedLoans');

    await box.put(loan.loanId, loan.toJson());
  }

  static List<Borrower> loadBorrowers() {
    final box = Hive.box<Map>('borrowers');

    return box.values
        .map((entry) => Borrower.fromMap(Map<String, dynamic>.from(entry)))
        .toList();
  }

  static List<Loan> loadLoans() {
    final box = Hive.box<Map>('activeLoans');

    return box.values
        .map((entry) => Loan.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
  }

  static List<Loan> loadUnresolvedLoans() {
    final box = Hive.box<Map>('unresolvedLoans');

    return box.values
        .map((entry) => Loan.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
  }

  static Future<void> deleteLoan(Loan loan) async {
    final box = Hive.box<Map>('activeLoans');

    await box.delete(loan.loanId);
  }

  static bool hasMigrated() {
    final box = Hive.box<bool>('settings');

    return box.get('hasMigrated') ?? false;
  }

  static Future<void> markMigrationComplete() async {
    final box = Hive.box<bool>('settings');

    await box.put('hasMigrated', true);
  }

  static bool hasLoan(String loanId) {
    final box = Hive.box<Map>('activeLoans');

    return box.containsKey(loanId);
  }

  static Future<void> migrateLegacyLoans() async {
    if (hasMigrated()) {
      return;
    }

    final storage = await JSONLoadSave.open();
    final legacyLoans = await storage.read();

    final hiveItemIds = loadLoans().map((loan) => loan.itemId).toSet();

    for (final loan in legacyLoans) {
      if (hasLoan(loan.loanId)) {
        continue;
      }

      if (hiveItemIds.contains(loan.itemId)) {
        await saveUnresolvedLoan(loan);
      } else {
        await saveLoan(loan);
        hiveItemIds.add(loan.itemId);
      }
    }

    await markMigrationComplete();
  }
}

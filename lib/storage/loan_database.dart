import 'dart:io';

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
  }

  static Future<void> saveBorrower(Borrower borrower) async {
    final box = Hive.box<Map>('borrowers');

    await box.put(borrower.userId, borrower.toMap());
  }

  static Future<void> saveLoan(Loan loan) async {
    final box = Hive.box<Map>('activeLoans');

    await box.put(loan.loanId, loan.toJson());
  }
}

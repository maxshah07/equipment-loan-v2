import 'package:equipment_loan_v1_starter_app/model/loan.dart';

int activeLoanCount(List<Loan> loans, String userId) {
  return loans.where((loan) => loan.userId == userId).length;
}

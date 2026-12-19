import 'package:uuid/uuid.dart';

final _uuid = const Uuid();

class Loan {
  final String loanId;
  final String itemId;
  final DateTime borrowedDateTime;
  final DateTime dueDateTime;

  Loan.load({
    required this.loanId,
    required this.borrowedDateTime,
    required this.dueDateTime,
    required this.itemId,
  });

  Loan({
    required this.borrowedDateTime,
    required this.dueDateTime,
    required this.itemId,
  }) : loanId = _uuid.v4();

  factory Loan.fromJson(Map<String, dynamic> json) => Loan.load(
    loanId: json['loanId'] as String,
    itemId: json['itemId'] as String,
    borrowedDateTime: DateTime.parse(json['borrowedDateTime'] as String),
    dueDateTime: DateTime.parse(json['dueDateTime'] as String),
  );

  Map<String, Object> toJson() => {
    'loanId': loanId,
    'itemId': itemId,
    'borrowedDateTime': borrowedDateTime.toString(),
    'dueDateTime': dueDateTime.toString(),
  };
}

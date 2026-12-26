import 'package:uuid/uuid.dart';

final _uuid = const Uuid();

class Borrower {
  final String userId;
  final String fullName;

  Borrower({required this.userId, required this.fullName});
  Borrower.create({required this.fullName}) : userId = _uuid.v4();

  Map<String, String> toMap() => {'userId': userId, 'fullName': fullName};

  factory Borrower.fromMap(Map<String, dynamic> map) {
    return Borrower(
      userId: map['userId'] as String,
      fullName: map['fullName'] as String,
    );
  }
}

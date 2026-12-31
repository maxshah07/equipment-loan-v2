import 'dart:io';

import 'package:equipment_loan_v1_starter_app/condition_photo.dart';
import 'package:equipment_loan_v1_starter_app/condition_photo_screen.dart';
import 'package:equipment_loan_v1_starter_app/loan_analytics.dart';
import 'package:equipment_loan_v1_starter_app/loan_notifications.dart';
import 'package:equipment_loan_v1_starter_app/loan_rules.dart';
import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:equipment_loan_v1_starter_app/model/borrower.dart';
import 'package:equipment_loan_v1_starter_app/storage/loan_database.dart';
import 'package:equipment_loan_v1_starter_app/view_condition_photo_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

var equipment = <String, String>{
  'ACM-01': 'Action Camera',
  'TRI-01': 'Travel tripod',
  'MIC-01': 'Shure microphone',
  'LPT-01': 'Dell Laptop',
  'AUD-01': 'Audio recorder',
  'GIM-01': 'Handheld gimbal',
};

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() {
    return _MainAppState();
  }
}

class _MainAppState extends State<MainApp> {
  ThemeMode themeMode = ThemeMode.light;

  void toggleTheme() {
    setState(() {
      themeMode = themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MCAST Equipment Loan Administration',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
      themeMode: themeMode,
      home: LoanDesk(onToggleTheme: toggleTheme),
    );
  }
}

class LoanDesk extends StatefulWidget {
  final VoidCallback onToggleTheme;

  const LoanDesk({super.key, required this.onToggleTheme});

  @override
  State<LoanDesk> createState() {
    return _LoanDeskState();
  }
}

class _LoanDeskState extends State<LoanDesk> {
  //switch to generate 200 entries for profiling and testing
  var largeCatalogue = true;

  List<Loan> loans = [];
  List<Borrower> borrowers = [];
  List<Loan> unresolvedLoans = [];
  bool loading = true;
  String? loadError;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    load();

    if (largeCatalogue) {
      equipment.addAll({
        for (var i = 1; i <= 200; i++) 'KIT-$i': 'Media kit $i',
      });
    }
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      loadError = null;
    });

    try {
      final result = await LoanNotifications.init();

      if (kDebugMode) {
        debugPrint('Notifications initialised: $result');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error initialising notifications: $e');
      }
    }

    try {
      await LoanDatabase.init();
      await LoanDatabase.migrateLegacyLoans();

      final savedBorrowers = LoanDatabase.loadBorrowers();
      final savedLoans = LoanDatabase.loadLoans();
      final savedUnresolvedLoans = LoanDatabase.loadUnresolvedLoans();

      if (!mounted) {
        return;
      }

      setState(() {
        borrowers = savedBorrowers;
        loans = savedLoans;
        unresolvedLoans = savedUnresolvedLoans;
        loading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error loading loans: $e');
      }

      if (!mounted) return;

      setState(() {
        loadError = 'Could not open saved loans.';
        loading = false;
      });
    }
  }

  Future<bool> persistBorrower(Borrower borrower) async {
    if (saving) return false;

    setState(() => saving = true);

    try {
      await LoanDatabase.saveBorrower(borrower);
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save borrower. Try Again.')),
        );
      }

      return false;
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Future<bool> persistLoan(Loan loan, XFile? photo) async {
    if (saving) return false;

    setState(() => saving = true);

    try {
      final String? filename = loan.filename;

      if (photo != null && filename != null) {
        ConditionPhoto photoService = ConditionPhoto();
        await photoService.saveConditionPhoto(photo, filename);
      }

      await LoanDatabase.saveLoan(loan);

      await LoanAnalytics.logEvent("item_borrowed");

      bool scheduled = false;

      try {
        scheduled = await LoanNotifications.scheduleReminder(
          loan,
          equipment[loan.itemId] ?? loan.itemId,
          demo: kDebugMode && const bool.fromEnvironment('DEMO_REMINDERS'),
        );
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error scheduling reminder: $e');
        }
      }

      if (!scheduled && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Loan saved, but the reminder couldn't be scheduled.",
            ),
          ),
        );
      }

      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save loan. Try Again.')),
        );
      }

      return false;
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Borrower? validateBorrow(String itemId, String borrowerId) {
    final int borrowerIndex = borrowers.indexWhere(
      (borrower) => borrower.userId == borrowerId,
    );

    if (borrowerIndex == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selected borrower could not be found.')),
      );
      return null;
    }

    if (saving || isOnLoan(itemId)) return null;

    if (activeLoanCount(loans, borrowerId) >= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selected borrower already has 2 active loans.'),
        ),
      );
      return null;
    }

    return borrowers[borrowerIndex];
  }

  Future<void> borrow(String itemId) async {
    final String? borrowerId = await Navigator.push(
      context,
      MaterialPageRoute<String>(
        builder: (context) =>
            SelectBorrowScreen(itemId: itemId, borrowers: borrowers),
      ),
    );

    if (borrowerId == null || !mounted) {
      return;
    }

    final Borrower? borrower = validateBorrow(itemId, borrowerId);

    if (borrower == null) return;

    final ConditionPhotoResult? result = await Navigator.push(
      context,
      MaterialPageRoute<ConditionPhotoResult>(
        builder: (context) => ConditionPhotoScreen(
          itemId: itemId,
          itemName: equipment[itemId] ?? itemId,
          borrowerName: borrower.fullName,
        ),
      ),
    );

    if (result == null || !mounted) {
      return;
    }

    if (validateBorrow(itemId, borrowerId) == null) return;

    final String? filename = result.photo == null ? null : const Uuid().v4();

    final borrowedDateTime = DateTime.now();
    final loan = Loan(
      itemId: itemId,
      borrowedDateTime: borrowedDateTime,
      dueDateTime: borrowedDateTime.add(const Duration(hours: 48)),
      uId: borrowerId,
      filename: filename,
    );

    bool success = await persistLoan(loan, result.photo);

    if (!success || !mounted) {
      return;
    }

    setState(() {
      loans.add(loan);
    });
  }

  bool isOnLoan(String itemId) => loans.any((loan) => loan.itemId == itemId);

  Future<void> returnLoan(Loan loan) async {
    if (saving) return;

    setState(() {
      saving = true;
    });

    try {
      final confirmed = await confirmReturn(loan);

      if (!mounted || confirmed != true) return;
      if (!loans.any((entry) => entry.loanId == loan.loanId)) return;

      await LoanDatabase.deleteLoan(loan);

      await LoanAnalytics.logEvent("item_returned");

      try {
        await LoanNotifications.cancelReminder(loan.loanId);
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error cancelling the reminder: $e');
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Equipment returned, but the reminder couldn't be cancelled.",
              ),
            ),
          );
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        loans.removeWhere((l) => l.loanId == loan.loanId);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't return loan. Try Again.")),
        );
      }

      return;
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  Future<void> viewConditionPhoto(Loan loan, String borrowerName) async {
    final String? filename = loan.filename;

    if (filename == null) return;

    ConditionPhoto photoService = ConditionPhoto();
    File? photo;

    try {
      photo = await photoService.loadConditionPhoto(filename);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to load condition photo.")),
        );
      }
      return;
    }

    if (!mounted) return;

    if (photo == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Couldn't retrieve photo.")));
      return;
    }

    final File loadedPhoto = photo;

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => ViewConditionPhotoScreen(
          itemId: loan.itemId,
          itemName: equipment[loan.itemId] ?? loan.itemId,
          borrowerName: borrowerName,
          photo: loadedPhoto,
        ),
      ),
    );
  }

  Future<bool?> confirmReturn(Loan loan) {
    final itemName = equipment[loan.itemId] ?? loan.itemId;

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Return equipment?'),
        content: Text('Mark $itemName as returned?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Return'),
          ),
        ],
      ),
    );
  }

  Widget buildCatalogue() {
    // Convert the map entries to a list once before building
    final entries = equipment.entries.toList();

    return ListView.builder(
      padding: EdgeInsets.all(12),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        var item = entries[index];
        return Card(
          child: ListTile(
            title: Text(item.value),

            subtitle: Text(
              '${item.key} · ${isOnLoan(item.key) ? 'On loan' : 'Available'}',
            ),

            trailing: TextButton(
              onPressed: saving || isOnLoan(item.key)
                  ? null
                  : () => borrow(item.key),
              child: const Text('Borrow'),
            ),
          ),
        );
      },
    );
  }

  final _uuidRegex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  String? spokenBorrowerId(String? userId) {
    if (userId != null && _uuidRegex.hasMatch(userId)) {
      return userId.substring(0, 8);
    }
    return userId;
  }

  Widget buildLoans() {
    if (loans.isEmpty) return const Center(child: Text('No active loans'));

    return ListView.builder(
      itemCount: loans.length,
      padding: const EdgeInsets.all(12),
      itemBuilder: (context, index) {
        var loan = loans[index];

        final position = borrowers.indexWhere(
          (borrower) => borrower.userId == loan.userId,
        );

        final String borrowerName = position == -1
            ? "Unknown User"
            : borrowers[position].fullName;

        return Card(
          child: ListTile(
            title: Text(equipment[loan.itemId] ?? loan.itemId),
            subtitle: Text(
              '$borrowerName${loan.userId == null ? "" : ' (${loan.userId})'}\nDue ${formatDueTime(loan.dueDateTime)}',
              semanticsLabel:
                  '$borrowerName${loan.userId == null ? "" : ' (${spokenBorrowerId(loan.userId)})'}\nDue ${formatDueTime(loan.dueDateTime)}',
            ),
            leading: loan.filename != null
                ? IconButton(
                    icon: const Icon(Icons.photo),
                    tooltip: "View condition photo",
                    onPressed: saving
                        ? null
                        : () => viewConditionPhoto(loan, borrowerName),
                  )
                : null,
            trailing: TextButton(
              onPressed: saving ? null : () => returnLoan(loan),
              child: Text(
                'Return',
                semanticsLabel:
                    'Return ${equipment[loan.itemId] ?? loan.itemId}',
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildUsers() {
    return Column(
      children: [
        FilledButton(
          onPressed: () async {
            final String? fullName = await Navigator.push(
              context,
              MaterialPageRoute<String>(
                builder: (context) => const UserFormScreen(),
              ),
            );

            if (fullName == null || !mounted) {
              return;
            }

            final Borrower borrower = Borrower.create(fullName: fullName);

            bool success = await persistBorrower(borrower);

            if (!success || !mounted) {
              return;
            }

            setState(() {
              borrowers.add(borrower);
            });
          },
          child: Text("Add User"),
        ),
        Expanded(child: buildUsersList()),
      ],
    );
  }

  Widget buildUsersList() {
    if (borrowers.isEmpty) {
      return const Text("No Users.");
    }

    return ListView.builder(
      itemCount: borrowers.length,
      padding: EdgeInsets.all(12),
      itemBuilder: (context, index) {
        final Borrower borrower = borrowers[index];

        return Card(
          child: ListTile(
            title: Text(borrower.fullName),
            subtitle: Text(borrower.userId),
            trailing: IconButton(
              onPressed: () async {
                final String? fullName = await Navigator.push(
                  context,
                  MaterialPageRoute<String>(
                    builder: (context) => UserFormScreen(borrower: borrower),
                  ),
                );

                if (fullName == null || !mounted) {
                  return;
                }

                final position = borrowers.indexWhere(
                  (b) => b.userId == borrower.userId,
                );

                if (position == -1) {
                  return;
                }

                Borrower updatedBorrower = Borrower(
                  userId: borrower.userId,
                  fullName: fullName,
                );

                bool success = await persistBorrower(updatedBorrower);

                if (!success || !mounted) {
                  return;
                }

                setState(() {
                  borrowers[position] = updatedBorrower;
                });
              },
              icon: Icon(Icons.edit),
              tooltip: "Edit User",
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (loadError != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(loadError!),
              FilledButton(onPressed: load, child: Text('Retry')),
            ],
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Equipment Loan"),
          actions: [
            IconButton(
              onPressed: widget.onToggleTheme,
              icon: const Icon(Icons.brightness_6),
              tooltip: "Toggle App Theme",
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: "Catalogue"),
              Tab(text: "Loans"),
              Tab(text: "Users"),
            ],
          ),
        ),
        body: TabBarView(
          children: [buildCatalogue(), buildLoans(), buildUsers()],
        ),
      ),
    );
  }

  String formatDueTime(DateTime dt) {
    final formats = MaterialLocalizations.of(context);
    final date = formats.formatMediumDate(dt);
    final time = formats.formatTimeOfDay(TimeOfDay.fromDateTime(dt));
    return '$date at $time';
  }
}

class UserFormScreen extends StatefulWidget {
  final Borrower? borrower;
  const UserFormScreen({super.key, this.borrower});

  @override
  State<UserFormScreen> createState() {
    return _UserFormScreenState();
  }
}

class _UserFormScreenState extends State<UserFormScreen> {
  final _formKey = GlobalKey<FormState>();
  String fullName = "";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.borrower == null ? "Add User" : "Edit User"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                decoration: const InputDecoration(labelText: 'Full Name'),
                initialValue: widget.borrower?.fullName,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Enter a Full Name";
                  }

                  return null;
                },
                onSaved: (value) => fullName = value!.trim(),
              ),
              FilledButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    _formKey.currentState!.save();
                    Navigator.pop(context, fullName);
                  }
                },
                child: Text("Save"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SelectBorrowScreen extends StatefulWidget {
  final String itemId;
  final List<Borrower> borrowers;

  const SelectBorrowScreen({
    super.key,
    required this.itemId,
    required this.borrowers,
  });

  @override
  State<StatefulWidget> createState() {
    return _SelectBorrowScreenState();
  }
}

class _SelectBorrowScreenState extends State<SelectBorrowScreen> {
  String? selectedBorrowerId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Select Borrower")),
      floatingActionButton: FilledButton(
        onPressed: selectedBorrowerId == null
            ? null
            : () => Navigator.pop(context, selectedBorrowerId),
        child: const Text("Continue"),
      ),
      body: Column(
        children: [
          Text(equipment[widget.itemId] ?? "Unknown Equipment"),
          Text(widget.itemId),
          Expanded(
            child: widget.borrowers.isEmpty
                ? const Center(child: Text("No Users."))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                    itemCount: widget.borrowers.length,
                    itemBuilder: (context, index) {
                      final Borrower borrower = widget.borrowers[index];
                      final bool isSelected =
                          selectedBorrowerId == borrower.userId;

                      return Card(
                        child: ListTile(
                          title: Text(borrower.fullName),
                          subtitle: Text(borrower.userId),
                          trailing: isSelected ? const Icon(Icons.check) : null,
                          selected: isSelected,
                          onTap: () {
                            setState(() {
                              selectedBorrowerId = borrower.userId;
                            });
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

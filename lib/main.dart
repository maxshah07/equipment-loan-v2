import 'package:equipment_loan_v1_starter_app/json_functions/json_load_save.dart';
import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:equipment_loan_v1_starter_app/model/borrower.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';

var equipment = <String, String>{
  'ACM-01': 'Action Camera',
  'TRI-01': 'Travel tripod',
  'MIC-01': 'Shure microphone',
  'LPT-01': 'Dell Laptop',
  'AUD-01': 'Audio recorder',
  'GIM-01': 'Handheld gimbal',
};

void main() {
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

  JSONLoadSave? jsonLoadSave;
  bool saving = false;
  List<Loan> loans = [];
  List<Borrower> borrowers = [
    Borrower(userId: 'USR-001', fullName: 'John Borg'),
    Borrower(userId: 'USR-002', fullName: 'John Borg'),
  ];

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
    try {
      final openedJSON = await JSONLoadSave.open();
      final savedLoans = await openedJSON.read();
      if (!mounted) return;
      setState(() {
        jsonLoadSave = openedJSON;
        if (kDebugMode) {
          debugPrint('Successfully loaded ${savedLoans.length} loans');
        }
        loans = savedLoans;
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error loading loans: $e');
      }

      if (!mounted) return;
      //setState(() => loadError = 'Could not open saved loans.');
    }
  }

  Future<void> save(List<Loan> updated) async {
    if (jsonLoadSave == null || saving) return;

    setState(() => saving = true);

    try {
      await jsonLoadSave!.write(updated);

      if (!mounted) return;

      setState(() {
        loans = updated;
      });

      if (kDebugMode) {
        debugPrint('Successfully saved ${loans.length} loans');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error saving loans: $e');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the change. Try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Future<void> borrow(String itemId) async {
    // if (saving || isOnLoan(itemId)) return;
    final borrowedDateTime = DateTime.now();
    final loan = Loan(
      itemId: itemId,
      borrowedDateTime: borrowedDateTime,
      dueDateTime: borrowedDateTime.add(const Duration(hours: 48)),
    );
    await save([...loans, loan]);
  }

  bool isOnLoan(String itemId) => loans.any((loan) => loan.itemId == itemId);

  Future<void> returnLoan(Loan loan) async {
    if (saving) return;
    await save(loans.where((entry) => entry.itemId != loan.itemId).toList());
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
              onPressed: saving || jsonLoadSave == null || isOnLoan(item.key)
                  ? null
                  : () => borrow(item.key),
              child: const Text('Borrow'),
            ),
          ),
        );
      },
    );
  }

  Widget buildLoans() {
    // Convert the map entries to a list once before building

    if (loans.isEmpty) return const Center(child: Text('No active loans'));
    return ListView.builder(
      itemCount: loans.length,
      padding: const EdgeInsets.all(12),
      itemBuilder: (context, index) {
        var loan = loans[index];
        return Card(
          child: ListTile(
            title: Text(equipment[loan.itemId] ?? loan.itemId),
            subtitle: Text('Due ${formatDueTime(loan.dueDateTime)}'),
            trailing: TextButton(
              onPressed: saving ? null : () => returnLoan(loan),
              child: const Text('Return'),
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
                builder: (context) => const AddUserScreen(),
              ),
            );

            if (fullName == null || !mounted) {
              return;
            }

            final Borrower borrower = Borrower.create(fullName: fullName);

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
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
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

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() {
    return _AddUserScreenState();
  }
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _formKey = GlobalKey<FormState>();
  String fullName = "";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add User")),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                decoration: const InputDecoration(labelText: 'Full Name'),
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

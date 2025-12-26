import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import '../db/db_helper.dart';

class SqlLogsScreen extends StatefulWidget {
  const SqlLogsScreen({Key? key}) : super(key: key);

  @override
  State<SqlLogsScreen> createState() => _SqlLogsScreenState();
}

class _SqlLogsScreenState extends State<SqlLogsScreen> {
  Database? db;

  final List<String> tables = ['logs', 'session','users','users_signup','users_logins'];

  String selectedTable = 'logs';
  List<Map<String, dynamic>> records = [];
  List<Map<String, dynamic>> filtered = [];

  bool loading = true;
  String searchText = '';

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) initDb();
  }

  Future<void> initDb() async {
    db = await DBHelper.db;
    await loadTable(selectedTable);
  }

  Future<void> loadTable(String table) async {
    setState(() => loading = true);

    try {
      final result = await db!.rawQuery('SELECT * FROM "$table"');
      records = result;
      filtered = result;
    } catch (e) {
      records = [];
      filtered = [];
      debugPrint('❌ Error loading $table: $e');
    }

    setState(() => loading = false);
  }

  void search(String text) {
    setState(() {
      searchText = text;
      filtered = records.where((row) {
        return row.values.any(
          (v) => v.toString().toLowerCase().contains(text.toLowerCase()),
        );
      }).toList();
    });
  }

  Future<void> exportJson() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$selectedTable.json');

    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(filtered),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('JSON saved: ${file.path}')),
    );
  }

  Future<void> exportCsv() async {
    if (filtered.isEmpty) return;

    final headers = filtered.first.keys.toList();
    final rows =
        filtered.map((e) => headers.map((h) => e[h]).join(',')).toList();

    final csv = ([headers.join(',')]..addAll(rows)).join('\n');

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$selectedTable.csv');
    await file.writeAsString(csv);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('CSV saved: ${file.path}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return const Scaffold(
        body: Center(child: Text('SQLite not supported on Web')),
      );
    }

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('SQL Logs'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              value: selectedTable,
              dropdownColor: theme.cardColor,
              items: tables
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(t),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                selectedTable = v;
                loadTable(v);
              },
              decoration: const InputDecoration(labelText: 'Select Table'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              onChanged: search,
              decoration: const InputDecoration(
                hintText: 'Search...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Records: ${filtered.length}',
                    style: theme.textTheme.bodyMedium),
                Row(
                  children: [
                    TextButton(onPressed: exportJson, child: const Text('JSON')),
                    TextButton(onPressed: exportCsv, child: const Text('CSV')),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      return Card(
                        margin: const EdgeInsets.all(8),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            const JsonEncoder.withIndent('  ')
                                .convert(filtered[i]),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: 'monospace',
                            ),
                          ),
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

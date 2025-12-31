import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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

  // ✅ dynamic tables
  List<String> tables = [];
  String? selectedTable;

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
    await _loadTables(); // ✅ load tables dynamically
  }

  // ✅ reads all user tables from sqlite_master
  Future<void> _loadTables() async {
    setState(() => loading = true);

    try {
      final res = await db!.rawQuery('''
        SELECT name 
        FROM sqlite_master 
        WHERE type='table'
        ORDER BY name
      ''');

      final all = res
          .map((e) => (e['name'] ?? '').toString())
          .where((t) => t.isNotEmpty)
          // hide system/internal tables
          .where((t) => !t.startsWith('sqlite_'))
          .where((t) => t != 'android_metadata')
          .toList();

      // ✅ prefer logs first if exists
      String? initial;
      if (all.contains('logs')) {
        initial = 'logs';
      } else {
        initial = all.isNotEmpty ? all.first : null;
      }

      setState(() {
        tables = all;
        selectedTable = initial;
      });

      if (initial != null) {
        await loadTable(initial);
      } else {
        setState(() {
          records = [];
          filtered = [];
          loading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Error loading tables: $e');
      setState(() {
        tables = [];
        selectedTable = null;
        records = [];
        filtered = [];
        loading = false;
      });
    }
  }

  Future<void> loadTable(String table) async {
    setState(() => loading = true);

    try {
      final result = await db!.rawQuery('SELECT * FROM "$table"');
      records = result;
      filtered = _applySearch(records, searchText);
    } catch (e) {
      records = [];
      filtered = [];
      debugPrint('❌ Error loading $table: $e');
    }

    setState(() => loading = false);
  }

  List<Map<String, dynamic>> _applySearch(List<Map<String, dynamic>> input, String text) {
    final q = text.trim().toLowerCase();
    if (q.isEmpty) return input;

    return input.where((row) {
      return row.values.any((v) => v.toString().toLowerCase().contains(q));
    }).toList();
  }

  void search(String text) {
    setState(() {
      searchText = text;
      filtered = _applySearch(records, searchText);
    });
  }

  Future<void> exportJson() async {
    if (selectedTable == null) return;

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
    if (selectedTable == null) return;
    if (filtered.isEmpty) return;

    final headers = filtered.first.keys.toList();

    String esc(dynamic v) {
      final s = (v ?? '').toString();
      // escape quotes and wrap in quotes if needed
      final needsQuotes = s.contains(',') || s.contains('\n') || s.contains('"');
      final cleaned = s.replaceAll('"', '""');
      return needsQuotes ? '"$cleaned"' : cleaned;
    }

    final rows = filtered.map((e) => headers.map((h) => esc(e[h])).join(',')).toList();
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
        actions: [
          IconButton(
            tooltip: 'Refresh tables',
            onPressed: _loadTables, // ✅ in case new tables were created
            icon: const Icon(Icons.refresh),
          ),
        ],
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
              onChanged: (v) async {
                if (v == null) return;
                setState(() => selectedTable = v);
                await loadTable(v);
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
                Text('Records: ${filtered.length}', style: theme.textTheme.bodyMedium),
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
                : filtered.isEmpty
                    ? const Center(child: Text('No records'))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          return Card(
                            margin: const EdgeInsets.all(8),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                const JsonEncoder.withIndent('  ').convert(filtered[i]),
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

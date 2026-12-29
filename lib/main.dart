import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'data/datasources/local/database/app_database.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Create the local SQLite database before the first screen is shown.
  await AppDatabase().database;

  runApp(
    const ProviderScope(
      child: HisaabApp(),
    ),
  );
}

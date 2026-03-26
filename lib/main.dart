import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/sync_service.dart'; // ← thêm

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // ← thêm
  SyncService().startListening();            // ← thêm
  runApp(const SapStockApp());
}

class SapStockApp extends StatelessWidget {
  const SapStockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SAP Stock Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
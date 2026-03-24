import 'package:flutter/material.dart';
import 'package:iso_project/screens/dashboard.dart';
import 'package:iso_project/screens/distributor_home.dart';
import 'package:iso_project/screens/retailer_home.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  final token = prefs.getString("token");
  final role = prefs.getString("role");

  runApp(MyApp(token: token, role: role));
}

class MyApp extends StatelessWidget {
  final String? token;
  final String? role;

  const MyApp({super.key, required this.token, required this.role});

  @override
  Widget build(BuildContext context) {
    Widget home;

    if (token == null) {
      home = LoginScreenWidget();
    } else {
      // 🔥 ROLE-BASED NAVIGATION
      if (role == "artisan") {
        home = const HomePage();
      } else if (role == "distributor") {
        home = DistributorHome();
      } else if (role == "retailer") {
        home = RetailerHome();
      } else {
        home = LoginScreenWidget(); // fallback
      }
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Parampara',
      theme: ThemeData(
        fontFamily: 'Sora',
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),

        // 🔥 FIX: MATCH APPBAR + STATUS BAR LOOK
        appBarTheme: const AppBarTheme(
          elevation: 0,
          backgroundColor: Color(0xFF4B39EF), // unified color
          foregroundColor: Colors.white,
        ),
      ),

      home: home,
    );
  }
}

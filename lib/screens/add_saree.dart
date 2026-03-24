import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';

class AddSaree extends StatefulWidget {
  @override
  _AddSareeState createState() => _AddSareeState();
}

class _AddSareeState extends State<AddSaree> {
  final pattern = TextEditingController();

  void addSaree() async {
    String? token = await ApiService.getToken();

    await http.post(
      Uri.parse("http://10.0.2.2:3000/saree/register"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"weaverId": "weaver1", "patternName": pattern.text}),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Add Saree")),
      body: Column(
        children: [
          TextField(controller: pattern),
          ElevatedButton(onPressed: addSaree, child: Text("Submit")),
        ],
      ),
    );
  }
}

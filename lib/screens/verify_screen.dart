import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:iso_project/screens/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dashboard.dart';

class VerificationScreen extends StatefulWidget {
  final String userId;
  VerificationScreen({required this.userId});

  @override
  _VerificationScreenState createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final aadhaarController = TextEditingController();
  XFile? machineImage;
  bool isLoading = false;

  Future<void> pickMachineImage() async {
    machineImage = await ImagePicker().pickImage(source: ImageSource.camera);
    setState(() {});
  }

  Future<void> verify() async {
    if (machineImage == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Upload machine image")));
      return;
    }

    if (aadhaarController.text.length != 12) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Enter valid Aadhaar")));
      return;
    }

    setState(() => isLoading = true);

    try {
      double score = 0.92; // dummy

      final res = await http.post(
        Uri.parse("http://10.0.2.2:3000/auth/verify-artisan"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "userId": widget.userId,
          "aadhaarNumber": aadhaarController.text,
          "loomAIScore": score,
          "gpsCoords": "Yeola",
        }),
      );

      final data = jsonDecode(res.body);
      print("VERIFY RESPONSE: $data");

      setState(() => isLoading = false);

      // ✅ SUCCESS
      if (res.statusCode == 200) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Verification Complete")));

        // 🔥 GO TO LOGIN (NOT HOME)
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => LoginScreenWidget()),
        );
      } else {
        throw Exception("Verification failed");
      }
    } catch (e) {
      setState(() => isLoading = false);

      print("ERROR: $e");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Something went wrong, please login again")),
      );

      // 🔥 ALWAYS GO TO LOGIN ON ERROR
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => LoginScreenWidget()),
      );
    }
  }

  Widget uploadBox(String title, VoidCallback onTap, XFile? file) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 16)),
        SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            height: 70,
            decoration: BoxDecoration(
              border: Border.all(color: Color(0xFF4B39EF)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: file == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.upload, color: Colors.black54),
                        Text("Tap to Upload"),
                      ],
                    )
                  : Text("Image Selected ✅"),
            ),
          ),
        ),
        SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF1F4F8),
      body: Column(
        children: [
          // 🔥 Gradient Header
          Container(
            height: 260,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF4B39EF),
                  Color(0xFFFF5963),
                  Color(0xFFEE8B60),
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.animation,
                    size: 40,
                    color: Color(0xFF4B39EF),
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  "Upload Documents",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                Text("Upload Important Pages"),
              ],
            ),
          ),

          // 🔥 Form Section
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                // Aadhaar Input
                TextField(
                  controller: aadhaarController,
                  keyboardType: TextInputType.number,
                  maxLength: 12,
                  decoration: InputDecoration(
                    labelText: "Aadhaar Number",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                SizedBox(height: 10),

                // Machine Image Upload
                uploadBox("Machine Image", pickMachineImage, machineImage),

                SizedBox(height: 10),

                // Button
                ElevatedButton(
                  onPressed: isLoading ? null : verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF4B39EF),
                    minimumSize: Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? CircularProgressIndicator(color: Colors.white)
                      : Text("Next"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class RetailerHome extends StatefulWidget {
  @override
  State<RetailerHome> createState() => _RetailerHomeState();
}

class _RetailerHomeState extends State<RetailerHome> {
  List products = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");

    final res = await http.get(
      Uri.parse("http://10.0.2.2:3000/products/all"),
      headers: {"Authorization": "Bearer $token"},
    );

    setState(() {
      products = jsonDecode(res.body);
      loading = false;
    });
  }

  /// 🔥 BUY FROM DISTRIBUTOR
  Future<void> buyProduct(String assetId, int price) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");

    await http.post(
      Uri.parse("http://10.0.2.2:3000/saree/transfer"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"assetId": assetId, "transferPrice": price}),
    );

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Purchased from Distributor ✅")));

    fetchProducts();
  }

  /// 🔥 SELL TO CUSTOMER
  Future<void> sellProduct(String assetId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");

    await http.post(
      Uri.parse("http://10.0.2.2:3000/saree/sale"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({
        "assetId": assetId,
        "salePrice": 10000, // 🔥 can make dynamic later
      }),
    );

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Sold to Customer 🎉")));

    fetchProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Retailer Dashboard"),
        backgroundColor: Color(0xFF4B39EF),
      ),

      body: loading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final item = products[index];

                return buildProductCard(item);
              },
            ),
    );
  }

  Widget buildProductCard(Map item) {
    final isOwnedByRetailer = item["currentOwner"] == "Retailer";

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: Row(
        children: [
          /// IMAGE
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child:
                item["image_url"] != null &&
                    item["image_url"].toString().isNotEmpty
                ? Image.network(
                    item["image_url"],
                    height: 70,
                    width: 70,
                    fit: BoxFit.cover,
                  )
                : Container(
                    height: 70,
                    width: 70,
                    color: Colors.grey[300],
                    child: Icon(Icons.image),
                  ),
          ),

          SizedBox(width: 12),

          /// DETAILS
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item["pattern_name"] ?? "Paithani",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text("Owner: ${item["currentOwner"]}"),
                Text(
                  "₹${item["price"] ?? 0}",
                  style: TextStyle(color: Colors.green),
                ),
              ],
            ),
          ),

          /// ACTION BUTTON
          isOwnedByRetailer
              ? ElevatedButton(
                  onPressed: () => sellProduct(item["asset_id"]),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text("Sell"),
                )
              : ElevatedButton(
                  onPressed: () =>
                      buyProduct(item["asset_id"], item["price"] ?? 0),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF4B39EF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text("Buy"),
                ),
        ],
      ),
    );
  }
}

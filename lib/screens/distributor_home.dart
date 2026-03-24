import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qr_flutter/qr_flutter.dart';

class DistributorHome extends StatefulWidget {
  @override
  State<DistributorHome> createState() => _DistributorHomeState();
}

class _DistributorHomeState extends State<DistributorHome> {
  int currentIndex = 0;

  List products = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  /// 🔥 FETCH MARKETPLACE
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

  /// 🔥 BUY PRODUCT
  Future<void> buyProduct(String assetId, int price) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");
    final userId = prefs.getString("userId");

    await http.post(
      Uri.parse("http://10.0.2.2:3000/saree/transfer"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({
        "assetId": assetId,
        "toOrgId": userId,
        "transferPrice": price,
      }),
    );

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Product Purchased ✅")));

    setState(() {
      currentIndex = 1;
    });
  }

  /// 🔥 MARKETPLACE UI
  Widget buildMarketplace() {
    if (loading) return Center(child: CircularProgressIndicator());

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: products.length,
      itemBuilder: (_, i) {
        final item = products[i];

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
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: item["image_url"] != null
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item["pattern_name"] ?? "",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text("By: ${item["weaver_id"]}"),
                    Text(
                      "₹${item["price"]}",
                      style: TextStyle(color: Colors.green),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () =>
                    buyProduct(item["asset_id"], item["price"] ?? 0),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF4B39EF),
                ),
                child: Text("Buy", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          currentIndex == 0 ? "Distributor Marketplace" : "My Inventory",
        ),
        backgroundColor: Color(0xFF4B39EF),
      ),
      body: currentIndex == 0 ? buildMarketplace() : DistributorInventory(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        selectedItemColor: Color(0xFF4B39EF),
        onTap: (i) {
          setState(() => currentIndex = i);
        },
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.store), label: "Market"),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: "Inventory",
          ),
        ],
      ),
      floatingActionButton: currentIndex == 1
          ? FloatingActionButton(
              backgroundColor: Color(0xFF4B39EF),
              child: Icon(Icons.qr_code_scanner),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => QRScannerPage()),
                );
              },
            )
          : null,
    );
  }
}

/// 🔥 INVENTORY PAGE
class DistributorInventory extends StatefulWidget {
  @override
  State<DistributorInventory> createState() => _DistributorInventoryState();
}

class _DistributorInventoryState extends State<DistributorInventory> {
  List products = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchInventory();
  }

  Future<void> fetchInventory() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");

    final res = await http.get(
      Uri.parse("http://10.0.2.2:3000/distributor/my-products"),
      headers: {"Authorization": "Bearer $token"},
    );

    setState(() {
      products = jsonDecode(res.body);
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return Center(child: CircularProgressIndicator());

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: products.length,
      itemBuilder: (_, i) {
        final item = products[i];

        return Container(
          margin: EdgeInsets.only(bottom: 16),
          padding: EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item["patternName"] ?? "",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),

              SizedBox(height: 10),

              Image.network(
                "https://gateway.pinata.cloud/ipfs/${item["ipfsCid"]}",
                height: 120,
                fit: BoxFit.cover,
              ),

              SizedBox(height: 10),

              Center(child: QrImageView(data: item["qrCodeId"], size: 120)),

              SizedBox(height: 10),

              Text("Owner: ${item["currentOwner"]}"),
              Text("Status: ${item["status"]}"),

              SizedBox(height: 10),

              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HistoryPage(item["assetId"]),
                    ),
                  );
                },
                child: Text("View Blockchain History"),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 🔥 QR SCANNER
class QRScannerPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Scan QR")),
      body: Container(),
    );
  }
}

/// 🔥 VERIFY PAGE
class VerifyPage extends StatefulWidget {
  final String qrId;
  VerifyPage(this.qrId);

  @override
  State<VerifyPage> createState() => _VerifyPageState();
}

class _VerifyPageState extends State<VerifyPage> {
  Map? data;

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    final res = await http.get(
      Uri.parse("http://10.0.2.2:3000/verify/${widget.qrId}"),
    );

    setState(() {
      data = jsonDecode(res.body);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (data == null) return Center(child: CircularProgressIndicator());

    final saree = data!["saree"];

    return Scaffold(
      appBar: AppBar(title: Text("Verification")),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              "Authentic ✅",
              style: TextStyle(fontSize: 20, color: Colors.green),
            ),

            SizedBox(height: 10),

            Text("Pattern: ${saree["patternName"]}"),
            Text("Weaver: ${saree["weaverName"]}"),
            Text("Village: ${saree["village"]}"),

            SizedBox(height: 10),

            Text("Owner: ${saree["currentOwner"]}"),
          ],
        ),
      ),
    );
  }
}

/// 🔥 HISTORY PAGE
class HistoryPage extends StatefulWidget {
  final String assetId;
  HistoryPage(this.assetId);

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List history = [];

  @override
  void initState() {
    super.initState();
    fetchHistory();
  }

  Future<void> fetchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");

    final res = await http.get(
      Uri.parse("http://10.0.2.2:3000/saree/history/${widget.assetId}"),
      headers: {"Authorization": "Bearer $token"},
    );

    setState(() {
      history = jsonDecode(res.body);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Blockchain History")),
      body: ListView.builder(
        itemCount: history.length,
        itemBuilder: (_, i) {
          final item = history[i];

          return ListTile(
            title: Text("TX: ${item["txId"]}"),
            subtitle: Text(item["timestamp"]),
          );
        },
      ),
    );
  }
}

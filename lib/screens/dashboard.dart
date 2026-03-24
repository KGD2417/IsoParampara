import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'addproduct_screen.dart';
import 'login_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int currentIndex = 0;

  Map<String, List> lifecycleData = {};

  List products = [];

  Map userData = {};
  int totalProducts = 0;
  int totalEarnings = 0;

  String currentLang = "en";

  Map<String, Map<String, String>> translations = {
    "en": {
      "good_morning": "Good morning",
      "featured": "Featured",
      "new_product": "New Product",
      "add_product": "+ Add Product",
      "product_lifecycle": "Product Lifecycle",
      "logout": "Logout",
      "products": "Products",
    },
    "mr": {
      "good_morning": "शुभ सकाळ",
      "featured": "वैशिष्ट्यीकृत",
      "new_product": "नवीन उत्पादन",
      "add_product": "+ उत्पादन जोडा",
      "product_lifecycle": "उत्पादन प्रवास",
      "logout": "बाहेर पडा",
      "products": "उत्पादने",
    },
  };

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchLifecycle(String assetId, String token) async {
    print("FETCHING LIFECYCLE FOR: $assetId");

    final res = await http.get(
      Uri.parse("http://10.0.2.2:3000/verify/asset/$assetId"),
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);

      print("FULL RESPONSE: $data");

      // 🔥 HANDLE BOTH CASES
      final lifecycle =
          data["provenanceLog"] ?? data["saree"]?["provenanceLog"] ?? [];

      print("FINAL LIFECYCLE: $lifecycle");

      setState(() {
        lifecycleData[assetId] = lifecycle;
      });
    } else {
      print("ERROR: ${res.body}");
    }
  }

  Future<void> fetchData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");
    print(token);

    if (token == null) return;

    final userId = parseJwt(token)["userId"];

    final profileRes = await http.get(
      Uri.parse("http://10.0.2.2:3000/weaver/$userId/profile"),
      headers: {"Authorization": "Bearer $token"},
    );

    final earningsRes = await http.get(
      Uri.parse("http://10.0.2.2:3000/weaver/$userId/earnings"),
      headers: {"Authorization": "Bearer $token"},
    );

    final countRes = await http.get(
      Uri.parse("http://10.0.2.2:3000/weaver/$userId/product-count"),
      headers: {"Authorization": "Bearer $token"},
    );

    final productListRes = await http.get(
      Uri.parse("http://10.0.2.2:3000/weaver/$userId/products-list"),
      headers: {"Authorization": "Bearer $token"},
    );

    products = jsonDecode(productListRes.body);

    for (var item in products) {
      if (item["asset_id"] != null) {
        fetchLifecycle(item["asset_id"], token);
      }
    }

    totalProducts = jsonDecode(countRes.body)["total"] ?? 0;
    final profileData = jsonDecode(profileRes.body);

    print("PROFILE PARSED: $profileData");

    if (profileData["error"] != null) {
      print("API ERROR: ${profileData["error"]}");
      return;
    }

    userData = profileData["weaver"] ?? {};

    setState(() {
      userData = profileData["weaver"] ?? {};
      totalEarnings = jsonDecode(earningsRes.body)["totalRoyaltyEarned"] ?? 0;
      totalProducts = jsonDecode(countRes.body)["total"] ?? 0;
      products = jsonDecode(productListRes.body);
    });

    print("PROFILE RESPONSE: ${profileRes.body}");
  }

  Map<String, dynamic> parseJwt(String token) {
    final parts = token.split('.');
    final payload = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );
    return jsonDecode(payload);
  }

  Widget buildStep(String title, String from, String to) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: Color(0xFF4B39EF),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.deepPurple.withOpacity(0.4),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            Container(width: 2, height: 40, color: Colors.grey.shade300),
          ],
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text("$from → $to"),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget buildLifecycleCard(Map product, List lifecycle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// TITLE
          Text(
            product["pattern_name"] ?? "Paithani",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          /// 🔥 TIMELINE
          Column(
            children: [
              // 🔥 FIRST STEP (REGISTRATION)
              buildStep("Registered", "Weaver", "Weaver"),

              // 🔥 LOOP THROUGH BLOCKCHAIN DATA
              ...lifecycle.map((step) {
                return buildStep(
                  step["isFinalSale"] == true ? "Sold" : "Transferred",
                  formatOrg(step["fromOrg"]),
                  formatOrg(step["toOrg"]),
                );
              }).toList(),
            ],
          ),
        ],
      ),
    );
  }

  String formatOrg(String org) {
    if (org == "Org1MSP") return "Weaver";
    if (org.toLowerCase().contains("distribut")) return "Distributor";
    if (org.toLowerCase().contains("realtor")) return "Retailer";
    if (org == "Consumer") return "Customer";
    return org;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.clear(); // 🔥 remove token + userId

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => LoginScreenWidget()),
      (route) => false,
    );
  }

  Widget buildDrawer() {
    return Drawer(
      child: Column(
        children: [
          /// 🔥 HEADER (PROFILE)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 40, bottom: 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF4B39EF), Color(0xFF6A5AE0)],
              ),
              borderRadius: BorderRadius.only(bottomRight: Radius.circular(30)),
            ),
            child: Column(
              children: [
                /// 🧑 PROFILE PLACEHOLDER
                CircleAvatar(
                  radius: 35,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 40, color: Colors.grey),
                ),

                const SizedBox(height: 10),

                /// NAME
                Text(
                  userData["weaverName"] ?? "Artisan",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                /// ID
                Text(
                  userData["weaverId"] ?? "",
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),

          /// MENU ITEMS
          Expanded(
            child: ListView(
              children: [
                buildDrawerItem(Icons.home, "Home", 0),
                buildDrawerItem(Icons.inventory, "Products", 1),
                buildDrawerItem(Icons.receipt, "Bills", 2),

                const Divider(),

                /// 🌍 LANGUAGE
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text("Language (${currentLang.toUpperCase()})"),
                  onTap: () {
                    setState(() {
                      currentLang = currentLang == "en" ? "mr" : "en";
                    });
                    Navigator.pop(context);
                  },
                ),

                /// 🚪 LOGOUT
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text("Logout"),
                  onTap: logout,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildDrawerItem(IconData icon, String title, int index) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      selected: currentIndex == index,
      onTap: () {
        setState(() {
          currentIndex = index;
        });
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [buildHome(), buildProducts(), buildBills()];
    print(userData['weaverId']); // ✅ correct
    print(userData['weaverName']); // ✅ correct

    return Scaffold(
      extendBodyBehindAppBar: true,
      drawer: buildDrawer(), // 🔥 ADD THIS
      body: pages[currentIndex],

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (i) => setState(() => currentIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: "Products",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.receipt), label: "Bills"),
        ],
      ),
    );
  }

  // 🏠 HOME TAB
  Widget buildHome() {
    return Column(
      children: [
        /// 🔥 HEADER
        AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent, // 🔥 important
            statusBarIconBrightness: Brightness.light, // Android
            statusBarBrightness: Brightness.dark, // iOS
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 70, 16, 30),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF4B39EF), Color(0xFF8AA1FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Row(
              children: [
                Builder(
                  builder: (context) => GestureDetector(
                    onTap: () => Scaffold.of(context).openDrawer(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.menu, color: Colors.white),
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                /// NAME + GREETING
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userData["weaverName"] ?? "Artisan",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        translations[currentLang]!["good_morning"]!,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),

                /// ICONS
                Row(
                  children: [
                    Icon(Icons.language, color: Colors.white),
                    const SizedBox(width: 16),
                    Icon(Icons.logout, color: Colors.white),
                  ],
                ),
              ],
            ),
          ),
        ),

        /// BODY
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// 🔍 SEARCH
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: "Search your sarees...",
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                /// FEATURED
                const Text(
                  "Featured",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 15),

                /// 🔥 SCROLLABLE CARDS
                SizedBox(
                  height: 190,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      buildFeaturedCard(
                        color1: const Color(0xFF4B39EF),
                        color2: const Color(0xFF6A5AE0),
                        title: "₹ $totalEarnings",
                        subtitle: "Total Sarees Profit",
                      ),
                      const SizedBox(width: 16),
                      buildFeaturedCard(
                        color1: const Color(0xFFFF5963),
                        color2: const Color(0xFFFF7A7A),
                        title: "$totalProducts",
                        subtitle: "Your Products",
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                /// NEW PRODUCT
                const Text(
                  "New Product",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                /// 🔥 ADD BUTTON (MATCH DESIGN)
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AddProductScreen()),
                    );

                    // 🔥 REFRESH AFTER RETURN
                    fetchData();
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF4B39EF), Color(0xFF6A5AE0)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.deepPurple.withOpacity(0.3),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: const Text(
                        "+ Add Product",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 25),

                const Text(
                  "Product Lifecycle",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 15),

                Column(
                  children: products.map((product) {
                    final assetId = product["asset_id"] ?? "";
                    final lifecycle = lifecycleData[assetId] ?? [];

                    return buildLifecycleCard(product, lifecycle);
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget buildFeaturedCard({
    required Color color1,
    required Color color2,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: 240,
      margin: const EdgeInsets.only(right: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [color1, color2]),
        boxShadow: [
          BoxShadow(
            color: color1.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          /// 🔥 TOP GRADIENT
          Container(
            height: 120,
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              gradient: LinearGradient(colors: [color1, color2]),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.currency_rupee, color: Colors.white),
                const Spacer(),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(subtitle, style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 📦 PRODUCTS TAB
  Widget buildProducts() {
    return Column(
      children: [
        /// HEADER
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 50, 16, 30),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4B39EF), Color(0xFF8AA1FF)],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => currentIndex = 0),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),

              const SizedBox(width: 12),

              const Text(
                "Product List",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        /// LIST
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final item = products[index];

              return Container(
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// TOP ROW
                    Row(
                      children: [
                        /// IMAGE (dummy for now)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child:
                              item["image_url"] != null &&
                                  item["image_url"].toString().isNotEmpty
                              ? Image.network(
                                  item["image_url"],
                                  height: 100,
                                  width: 100,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      height: 100,
                                      width: 100,
                                      color: Colors.grey[300],
                                      child: Icon(Icons.image_not_supported),
                                    );
                                  },
                                )
                              : Container(
                                  height: 100,
                                  width: 100,
                                  color: Colors.grey[300],
                                  child: Icon(Icons.image),
                                ),
                        ),

                        const SizedBox(width: 12),

                        /// TITLE + PRICE
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item["pattern_name"] ?? "Paithani",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                              Text(
                                "DraftID: ${item["draft_id"].toString().substring(0, 4)}",
                              ),
                              Text(
                                "Hours of Work: ${item["hours_of_work"] ?? 1}",
                                style: const TextStyle(color: Colors.orange),
                              ),
                            ],
                          ),
                        ),

                        Text(
                          "₹" + item["price"].toString() ?? "₹4000",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    /// DESCRIPTION
                    Text(
                      "Handwoven Paithani saree made from pure silk with traditional motifs.",
                      style: TextStyle(color: Colors.grey[600]),
                    ),

                    const SizedBox(height: 12),

                    /// BUTTONS
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF4B39EF), Color(0xFF6A5AE0)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                              child: Text(
                                "Edit",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(child: Text("Remove")),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // 🧾 BILLS TAB
  Widget buildBills() {
    return const Center(child: Text("Bills & Transactions (Coming Soon)"));
  }
}

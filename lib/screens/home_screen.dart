import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../db_helper.dart';
import '../models.dart';
import 'login_screen.dart';
import 'form_screen.dart';
import 'detail_screen.dart';
import 'dart:io';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Variabel Data
  List<Salad> _allSalad = [];
  List<Salad> _foundSalad = [];
  bool _isLoading = true;

  // Variabel Dashboard
  double _totalAssetValue = 0;
  int _lowStockCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshSaladList();
  }

  // --- LOGIC DATABASE & DASHBOARD ---

  Future<void> _refreshSaladList() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.readAllSalad();

    // Hitung Data Dashboard
    double totalValue = 0;
    int lowStock = 0;

    for (var item in data) {
      totalValue += (item.harga * item.stok); // Hitung total aset
      if (item.stok < 5) lowStock++; // Hitung stok menipis
    }

    if (mounted) {
      setState(() {
        _allSalad = data;
        _foundSalad = data;
        _totalAssetValue = totalValue;
        _lowStockCount = lowStock;
        _isLoading = false;
      });
    }
  }

  void _runFilter(String keyword) {
    List<Salad> results = [];
    if (keyword.isEmpty) {
      results = _allSalad;
    } else {
      results = _allSalad
          .where((item) =>
              item.type.toLowerCase().contains(keyword.toLowerCase()) ||
              item.name.toLowerCase().contains(keyword.toLowerCase()))
          .toList();
    }
    setState(() {
      _foundSalad = results;
    });
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Urutkan Data", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.sort_by_alpha),
                title: const Text("Nama (A-Z)"),
                onTap: () {
                  setState(() => _foundSalad.sort((a, b) => a.name.compareTo(b.name)));
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.monetization_on_outlined),
                title: const Text("Harga (Termahal)"),
                onTap: () {
                  setState(() => _foundSalad.sort((a, b) => b.harga.compareTo(a.harga)));
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                title: const Text("Stok (Paling Sedikit)"),
                onTap: () {
                  setState(() => _foundSalad.sort((a, b) => a.stok.compareTo(b.stok)));
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _logout() async {
    // Tampilkan dialog konfirmasi
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Konfirmasi Logout"),
        content: const Text("Apakah Anda yakin ingin keluar?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Keluar", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (shouldLogout == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }

  // --- HELPER FUNCTIONS ---

  String _formatRupiah(num price) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(price);
  }

  File? _getImageFromDescription(String description) {
    RegExp imgExp = RegExp(r'\[Img: (.+)\]');
    Match? imgMatch = imgExp.firstMatch(description);
    if (imgMatch != null) {
      String path = imgMatch.group(1)!;
      File imgFile = File(path);
      if (imgFile.existsSync()) return imgFile;
    }
    return null;
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  // --- WIDGET BUILDER ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest, // Soft background
      
      // Custom AppBar
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 20,
        title: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Colors.black,
              child: Icon(Icons.person, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const Text(
                  "Admin Gudang",
                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.red),
            onPressed: _logout,
          )
        ],
      ),

      body: Column(
        children: [
          // --- 1. DASHBOARD SUMMARY SECTION ---
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Column(
              children: [
                // Horizontal Scroll untuk Summary Cards
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // Card 1: Total Aset (Uang)
                      _buildSummaryCard(
                        title: "Total Aset",
                        value: _formatRupiah(_totalAssetValue),
                        icon: Icons.monetization_on,
                        color: Theme.of(context).colorScheme.primary,
                        textColor: Theme.of(context).colorScheme.onPrimary,
                      ),
                      const SizedBox(width: 12),

                      // Card 2: Total Produk
                      _buildSummaryCard(
                        title: "Total Salad",
                        value: "${_foundSalad.length} Unit",
                        icon: Icons.inventory_2,
                        color: Theme.of(context).colorScheme.secondary,
                        textColor: Theme.of(context).colorScheme.onSecondary,
                      ),
                      const SizedBox(width: 12),

                      // Card 3: Alert Stok
                      _buildSummaryCard(
                        title: "Stok Menipis",
                        value: "$_lowStockCount Item",
                        icon: Icons.warning_rounded,
                        color: Theme.of(context).colorScheme.error,
                        textColor: Theme.of(context).colorScheme.onError,
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),

                // Search Bar
                TextField(
                  onChanged: (value) => _runFilter(value),
                  decoration: InputDecoration(
                    hintText: "Cari Type / Nama...",
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.filter_list),
                      onPressed: _showSortOptions,
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  ),
                ),
              ],
            ),
          ),

          // --- 2. GRID LIST PRODUK ---
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _foundSalad.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
                            const SizedBox(height: 10),
                            Text("Belum ada data salad", style: TextStyle(color: Colors.grey[500])),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 80), // Bottom padding buat FAB
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.7, // Card lebih tinggi
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                        ),
                        itemCount: _foundSalad.length,
                        itemBuilder: (context, index) {
                          final salad = _foundSalad[index];
                          File? imageFile = _getImageFromDescription(salad.deskripsi);
                          bool isLowStock = salad.stok < 5;

                          return GestureDetector(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => DetailScreen(salad: salad)),
                              );
                              _refreshSaladList();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withAlpha(26),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  )
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // --- Bagian Gambar ---
                                  Expanded(
                                    flex: 3,
                                    child: Stack(
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(
                                            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                            color: Colors.grey[200],
                                            image: imageFile != null
                                                ? DecorationImage(
                                                    image: FileImage(imageFile),
                                                    fit: BoxFit.cover,
                                                  )
                                                : null,
                                          ),
                                          child: imageFile == null
                                              ? const Center(child: Icon(Icons.image, size: 40, color: Colors.grey))
                                              : null,
                                        ),
                                        // Badge Stok (Jika sedikit)
                                        if (isLowStock)
                                          Positioned(
                                            top: 10,
                                            right: 10,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.red,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: const Text(
                                                "Sisa Sedikit!",
                                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),

                                  // --- Bagian Info ---
                                  Expanded(
                                    flex: 2,
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              // Badge Type
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey[100],
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  salad.type.toUpperCase(),
                                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black54),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                salad.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                              ),
                                            ],
                                          ),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                _formatRupiah(salad.harga).replaceAll(",00", ""), // Hapus desimal
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13,
                                                  color: Colors.black
                                                ),
                                              ),
                                              Text(
                                                "Stok: ${salad.stok}",
                                                style: TextStyle(fontSize: 11, color: isLowStock ? Colors.red : Colors.grey),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),

      // FAB Kekinian (Floating Action Button)
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FormScreen()),
          );
          _refreshSaladList();
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        icon: Icon(Icons.add_shopping_cart, color: Theme.of(context).colorScheme.onPrimary),
        label: Text("Tambah Stok", style: TextStyle(color: Theme.of(context).colorScheme.onPrimary)),
      ),
    );
  }

  // Widget Helper untuk Kartu Summary
  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      width: 150, // Lebar fixed agar seragam
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(77),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: textColor.withAlpha(204), size: 28),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(color: textColor.withAlpha(179), fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
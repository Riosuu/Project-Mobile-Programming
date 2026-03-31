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
  List<Prize> _allPrizes = [];
  List<Prize> _foundPrizes = [];
  bool _isLoading = true;

  // Variabel Dashboard
  double _totalPrizeValue = 0;
  int _totalParticipants = 0;
  int _pendingDraws = 0;

  @override
  void initState() {
    super.initState();
    _refreshPrizeList();
  }

  // --- LOGIC DATABASE & DASHBOARD ---

  Future<void> _refreshPrizeList() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.readAllPrizes();
    final participants = await DatabaseHelper.instance.readAllParticipants();
    final draws = await DatabaseHelper.instance.readAllDrawResults();

    // Hitung Data Dashboard
    double totalValue = 0;
    int totalParts = participants.length;
    int pending = data.length - draws.length; // Prizes without draw

    for (var item in data) {
      totalValue += item.value;
    }

    if (mounted) {
      setState(() {
        _allPrizes = data;
        _foundPrizes = data;
        _totalPrizeValue = totalValue;
        _totalParticipants = totalParts;
        _pendingDraws = pending;
        _isLoading = false;
      });
    }
  }

  void _runFilter(String keyword) {
    List<Prize> results = [];
    if (keyword.isEmpty) {
      results = _allPrizes;
    } else {
      results = _allPrizes
          .where((item) =>
              item.category.toLowerCase().contains(keyword.toLowerCase()) ||
              item.name.toLowerCase().contains(keyword.toLowerCase()))
          .toList();
    }
    setState(() {
      _foundPrizes = results;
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
              const Text("Urutkan Hadiah", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.sort_by_alpha),
                title: const Text("Nama (A-Z)"),
                onTap: () {
                  setState(() => _foundPrizes.sort((a, b) => a.name.compareTo(b.name)));
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.monetization_on_outlined),
                title: const Text("Nilai (Tertinggi)"),
                onTap: () {
                  setState(() => _foundPrizes.sort((a, b) => b.value.compareTo(a.value)));
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.category),
                title: const Text("Kategori (A-Z)"),
                onTap: () {
                  setState(() => _foundPrizes.sort((a, b) => a.category.compareTo(b.category)));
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

  String? _getImagePathFromPrize(Prize prize) {
    return prize.imagePath.isEmpty ? null : prize.imagePath;
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      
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
                  "Admin Undian",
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
          // DASHBOARD SUMMARY
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildSummaryCard(
                        title: "Total Nilai Hadiah",
                        value: _formatRupiah(_totalPrizeValue),
                        icon: Icons.card_giftcard,
                        color: Theme.of(context).colorScheme.primary,
                        textColor: Theme.of(context).colorScheme.onPrimary,
                      ),
                      const SizedBox(width: 12),
                      _buildSummaryCard(
                        title: "Total Peserta",
                        value: "$_totalParticipants Orang",
                        icon: Icons.people,
                        color: Theme.of(context).colorScheme.secondary,
                        textColor: Theme.of(context).colorScheme.onSecondary,
                      ),
                      const SizedBox(width: 12),
                      _buildSummaryCard(
                        title: "Undian Tertunda",
                        value: "$_pendingDraws Hadiah",
                        icon: Icons.casino,
                        color: Theme.of(context).colorScheme.tertiary,
                        textColor: Theme.of(context).colorScheme.onTertiary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  onChanged: (value) => _runFilter(value),
                  decoration: InputDecoration(
                    hintText: "Cari nama / kategori hadiah...",
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.tune),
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

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _foundPrizes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.card_giftcard_outlined, size: 80, color: Colors.grey[300]),
                            const SizedBox(height: 10),
                            Text("Belum ada hadiah", style: TextStyle(color: Colors.grey[500], fontSize: 16)),
                            const SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: _refreshPrizeList,
                              child: const Text("Muat ulang"),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 80),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.7,
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                        ),
                        itemCount: _foundPrizes.length,
                        itemBuilder: (context, index) {
                          final prize = _foundPrizes[index];
                          String? imagePath = _getImagePathFromPrize(prize);
                          File? imageFile = imagePath != null ? File(imagePath) : null;
                          bool hasWinner = false; // Check if has draw result

                          return GestureDetector(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => DetailScreen(prize: prize)),
                              );
                              _refreshPrizeList();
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
                                  Expanded(
                                    flex: 3,
                                    child: Stack(
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(
                                            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                            color: Colors.grey[200],
                                            image: imageFile != null && imageFile!.existsSync()
                                                ? DecorationImage(
                                                    image: FileImage(imageFile!),
                                                    fit: BoxFit.cover,
                                                  )
                                                : null,
                                          ),
                                          child: imageFile == null || !imageFile!.existsSync()
                                              ? const Center(child: Icon(Icons.card_giftcard_outlined, size: 40, color: Colors.grey))
                                              : null,
                                        ),
                                        if (!hasWinner)
                                          Positioned(
                                            top: 10,
                                            right: 10,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.orange,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: const Text(
                                                "Undian Belum",
                                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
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
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey[100],
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  prize.category.toUpperCase(),
                                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black54),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                prize.name,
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
                                                _formatRupiah(prize.value),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13,
                                                  color: Colors.black
                                                ),
                                              ),
                                              Text(
                                                prize.sponsor.isEmpty ? "Sponsor" : prize.sponsor,
                                                style: const TextStyle(fontSize: 11, color: Colors.grey),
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

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FormScreen()),
          );
          _refreshPrizeList();
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        icon: const Icon(Icons.add_gift),
        label: Text("Tambah Hadiah", style: TextStyle(color: Theme.of(context).colorScheme.onPrimary)),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      width: 150,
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

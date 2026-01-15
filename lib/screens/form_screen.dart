import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../db_helper.dart';
import '../models.dart';

class FormScreen extends StatefulWidget {
  final Salad? salad; // Jika null = Mode Tambah, Jika ada data = Mode Edit
  const FormScreen({super.key, this.salad});

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _typeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();
  final _stokCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  // Variabel Data Tambahan
  String? _selectedPortion;
  final List<String> _portions = ['1', '2', '3', '4', '5'];
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    // Jika Mode Edit: Isi form dengan data lama
    if (widget.salad != null) {
      _typeCtrl.text = widget.salad!.type;
      _nameCtrl.text = widget.salad!.name;
      _hargaCtrl.text = widget.salad!.harga.toString();
      _stokCtrl.text = widget.salad!.stok.toString();

      // Bongkar data hidden dari deskripsi
      _extractDataFromDescription(widget.salad!.deskripsi);
    }
  }

  // --- LOGIC: IMAGE & DATA HANDLING ---

  void _extractDataFromDescription(String description) {
    String cleanDesc = description;

    // 1. Ambil Porsi [Portion: 2]
    RegExp portionExp = RegExp(r'\[Portion: (\d+)\]');
    Match? portionMatch = portionExp.firstMatch(cleanDesc);
    if (portionMatch != null) {
      setState(() => _selectedPortion = portionMatch.group(1));
      cleanDesc = cleanDesc.replaceAll(portionMatch.group(0)!, '').trim();
    }

    // 2. Ambil Path Gambar [Img: /path/...]
    RegExp imgExp = RegExp(r'\[Img: (.+)\]');
    Match? imgMatch = imgExp.firstMatch(cleanDesc);
    if (imgMatch != null) {
      String path = imgMatch.group(1)!;
      File imgFile = File(path);
      if (imgFile.existsSync()) {
        setState(() => _selectedImage = imgFile);
      }
      cleanDesc = cleanDesc.replaceAll(imgMatch.group(0)!, '').trim();
    }

    // Set deskripsi bersih ke text field (tanpa tag aneh-aneh)
    _descCtrl.text = cleanDesc;
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    // Buka galeri
    final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 50); // Compress dikit biar ringan

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _saveData() async {
    if (_formKey.currentState!.validate()) {
      // Sanitasi Input: Hapus titik/koma dari harga biar jadi integer murni
      String cleanHarga = _hargaCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      String cleanStok = _stokCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');

      // Gabungkan kembali data ke string Deskripsi
      String finalDesc = _descCtrl.text;
      if (_selectedPortion != null) finalDesc += " [Portion: $_selectedPortion]";
      if (_selectedImage != null) {
        finalDesc += " [Img: ${_selectedImage!.path}]";
      }

      final salad = Salad(
        id: widget.salad?.id,
        type: _typeCtrl.text,
        name: _nameCtrl.text,
        harga: int.parse(cleanHarga),
        stok: int.parse(cleanStok),
        deskripsi: finalDesc,
      );

      if (widget.salad == null) {
        await DatabaseHelper.instance.createSalad(salad);
      } else {
        await DatabaseHelper.instance.updateSalad(salad);
      }

      if (mounted) Navigator.pop(context); // Tutup layar
    }
  }

  // --- UI COMPONENTS ---

  InputDecoration _modernInputStyle(String label, String hint,
      {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon:
          icon != null ? Icon(icon, color: Colors.grey[600], size: 20) : null,
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      filled: true,
      fillColor: Colors.grey[50], // Abu sangat muda
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none, // Hilangkan garis default
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
            color: Colors.black, width: 1.5), // Garis hitam saat aktif
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          widget.salad == null ? "Tambah Stok" : "Edit Produk",
          style:
              const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        centerTitle: true,
      ),

      // Tombol Simpan Melayang di Bawah
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(13),
                blurRadius: 10,
                offset: const Offset(0, -5))
          ],
        ),
        child: ElevatedButton(
          onPressed: _saveData,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
          child: const Text("SIMPAN DATA",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- 1. IMAGE PICKER CARD ---
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 220,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(24),
                      // PERBAIKAN DI SINI:
                      // Menggunakan BorderStyle.solid saja
                      border: Border.all(
                        color: _selectedImage != null
                            ? Colors.transparent
                            : Colors.grey[300]!,
                        width: 2,
                        style: BorderStyle.solid,
                      ),
                      image: _selectedImage != null
                          ? DecorationImage(
                              image: FileImage(_selectedImage!),
                              fit: BoxFit.cover,
                            )
                          : null,
                      boxShadow: _selectedImage != null
                          ? [
                              BoxShadow(
                                  color: Colors.black.withAlpha(26),
                                  blurRadius: 15,
                                  offset: const Offset(0, 5))
                            ]
                          : [],
                    ),
                    child: _selectedImage == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.add_a_photo_rounded,
                                    size: 30, color: Colors.black),
                              ),
                              const SizedBox(height: 12),
                              const Text("Upload Foto Salad",
                                  style: TextStyle(
                                      color: Colors.grey,
                                      fontWeight: FontWeight.w600)),
                            ],
                          )
                        : Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: CircleAvatar(
                                backgroundColor: Colors.black.withAlpha(153),
                                radius: 18,
                                child: const Icon(Icons.edit,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // --- 2. INFORMASI PRODUK ---
              const Text("Detail Produk",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 15),

              // Type
              TextFormField(
                controller: _typeCtrl,
                textCapitalization:
                    TextCapitalization.characters, // Otomatis huruf besar
                decoration: _modernInputStyle("Type", "ex: GREEN SALAD, CAESAR",
                    icon: Icons.category),
                validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 15),

              // Name
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: _modernInputStyle(
                    "Nama Salad", "ex: Caesar Salad",
                    icon: Icons.restaurant),
                validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 15),

              // Row: Porsi & Stok
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedPortion,
                      decoration: _modernInputStyle("Porsi", "",
                          icon: Icons.restaurant_menu),
                      items: _portions
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedPortion = v),
                      validator: (v) => widget.salad == null && v == null
                          ? 'Pilih!'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: TextFormField(
                      controller: _stokCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _modernInputStyle("Stok", "0",
                          icon: Icons.inventory),
                      validator: (v) => v!.isEmpty ? 'Isi stok' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),

              // Harga
              TextFormField(
                controller: _hargaCtrl,
                keyboardType: TextInputType.number,
                decoration: _modernInputStyle("Harga Jual", "0",
                        icon: Icons.attach_money)
                    .copyWith(
                  prefixText: "Rp ",
                  prefixStyle: const TextStyle(
                      color: Colors.black, fontWeight: FontWeight.bold),
                ),
                validator: (v) => v!.isEmpty ? 'Isi harga' : null,
              ),
              const SizedBox(height: 15),

              // Deskripsi
              TextFormField(
                controller: _descCtrl,
                maxLines: 4,
                decoration: _modernInputStyle("Catatan Tambahan",
                    "Bahan-bahan, rasa, dll...",
                    icon: Icons.notes),
              ),

              // Spacing bawah agar tidak tertutup tombol simpan
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
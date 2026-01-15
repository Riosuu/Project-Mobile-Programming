class User {
  int? id;
  String username;
  String password;

  User({this.id, required this.username, required this.password});

  Map<String, dynamic> toMap() {
    return {'id': id, 'username': username, 'password': password};
  }
}

class Salad {
  int? id;
  String type;
  String name;
  int harga;
  int stok;
  String deskripsi;

  Salad({
    this.id,
    required this.type,
    required this.name,
    required this.harga,
    required this.stok,
    required this.deskripsi,
  });

  // Konversi dari Object ke Map (untuk Database)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'name': name,
      'harga': harga,
      'stok': stok,
      'deskripsi': deskripsi,
    };
  }

  // Konversi dari Map ke Object (dari Database)
  factory Salad.fromMap(Map<String, dynamic> map) {
    return Salad(
      id: map['id'],
      type: map['type'],
      name: map['name'],
      harga: map['harga'],
      stok: map['stok'],
      deskripsi: map['deskripsi'],
    );
  }
}

class User {
  int? id;
  String username;
  String password;

  User({this.id, required this.username, required this.password});

  Map<String, dynamic> toMap() {
    return {'id': id, 'username': username, 'password': password};
  }
}

class Prize {
  int? id;
  String name;
  String category;
  String description;
  String imagePath;
  String sponsor;
  double value; // Est value in Rp

  Prize({
    this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.imagePath,
    required this.sponsor,
    required this.value,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'description': description,
      'imagePath': imagePath,
      'sponsor': sponsor,
      'value': value,
    };
  }

  factory Prize.fromMap(Map<String, dynamic> map) {
    return Prize(
      id: map['id'],
      name: map['name'],
      category: map['category'],
      description: map['description'],
      imagePath: map['imagePath'],
      sponsor: map['sponsor'],
      value: map['value'],
    );
  }
}

class Participant {
  int? id;
  String name;
  String phone;
  String email;
  int entries;

  Participant({
    this.id,
    required this.name,
    required this.phone,
    this.email = '',
    this.entries = 1,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'entries': entries,
    };
  }

  factory Participant.fromMap(Map<String, dynamic> map) {
    return Participant(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      email: map['email'],
      entries: map['entries'],
    );
  }
}

class DrawResult {
  int? id;
  String drawId;
  int prizeId;
  int winnerId;
  DateTime drawDate;

  DrawResult({
    this.id,
    required this.drawId,
    required this.prizeId,
    required this.winnerId,
    required this.drawDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'drawId': drawId,
      'prizeId': prizeId,
      'winnerId': winnerId,
      'drawDate': drawDate.toIso8601String(),
    };
  }

  factory DrawResult.fromMap(Map<String, dynamic> map) {
    return DrawResult(
      id: map['id'],
      drawId: map['drawId'],
      prizeId: map['prizeId'],
      winnerId: map['winnerId'],
      drawDate: DateTime.parse(map['drawDate']),
    );
  }
}

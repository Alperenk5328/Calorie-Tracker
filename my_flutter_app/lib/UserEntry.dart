class UserEntry {
  final String name;
  final String surname;
  final String email;
  final String password;
  final String age;
  final String weight;

  UserEntry({
    required this.name,
    required this.surname,
    required this.email,
    required this.password,
    required this.age,
    required this.weight,
  });

  // Veriyi JSON formatına dönüştürme
  Map<String, String> toMap() {
    return {
      'name': name,
      'surname': surname,
      'email': email,
      'password': password,
      'age': age,
      'weight': weight,
    };
  }

  // JSON verisini alıp UserEntry'ye dönüştürme
  factory UserEntry.fromMap(Map<String, String> map) {
    return UserEntry(
      name: map['name'] ?? '',
      surname: map['surname'] ?? '',
      email: map['email'] ?? '',
      password: map['password'] ?? '',
      age: map['age'] ?? '',
      weight: map['weight'] ?? '',
    );
  }
}

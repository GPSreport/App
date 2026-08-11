/// Modelo para el estado del usuario
class UserStatus {
  final String nombre;
  final String email;
  final bool verificado;
  final String estadoTexto;

  UserStatus({
    required this.nombre,
    required this.email,
    required this.verificado,
    required this.estadoTexto,
  });

  factory UserStatus.fromJson(Map<String, dynamic> json) {
    return UserStatus(
      nombre: json['nombre'] ?? '',
      email: json['email'] ?? '',
      verificado: json['verificado'] ?? false,
      estadoTexto: json['estado_texto'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'email': email,
      'verificado': verificado,
      'estado_texto': estadoTexto,
    };
  }
}

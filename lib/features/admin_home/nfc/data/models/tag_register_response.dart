class TagRegisterResponse {
  final bool continuarFlujo;
  final String mensaje;

  TagRegisterResponse({
    required this.continuarFlujo,
    required this.mensaje,
  });

  factory TagRegisterResponse.fromJson(Map<String, dynamic> json) {
    return TagRegisterResponse(
      continuarFlujo: json["continuar_flujo"] == true,
      mensaje: (json["mensaje"] ?? "").toString(),
    );
  }
}

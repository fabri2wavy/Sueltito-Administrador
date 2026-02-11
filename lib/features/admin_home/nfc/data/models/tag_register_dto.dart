class TagRegisterDto {
  final String tagUid;
  final String tipoChip;
  final String informacionAdicional;

  TagRegisterDto({
    required this.tagUid,
    required this.tipoChip,
    required this.informacionAdicional,
  });

  Map<String, dynamic> toJson() => {
        "tag_uid": tagUid,
        "tipo_chip": tipoChip,
        "informacion_adicional": informacionAdicional,
      };
}

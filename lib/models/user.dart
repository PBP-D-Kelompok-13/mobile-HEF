import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class User {
  User({
    this.id,
    required this.username,
    required this.email,
    required this.dateOfBirth,
  });

  @JsonKey(includeToJson: false)
  final int? id;
  String username;
  String email;
  DateTime dateOfBirth;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

  Map<String, dynamic> toJson() => _$UserToJson(this);
}

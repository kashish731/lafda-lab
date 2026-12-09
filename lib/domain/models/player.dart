/// A participant in a party, identified only by a nickname and avatar style.
///
/// Real names, contact details and photos are intentionally not modelled.
class Player {
  const Player({
    required this.id,
    required this.nickname,
    this.avatarIndex = 0,
  });

  /// Session-local identifier; never derived from personal data.
  final String id;
  final String nickname;

  /// Index into the curated icon + colour avatar palette (0..7).
  final int avatarIndex;

  Player copyWith({String? nickname, int? avatarIndex}) => Player(
    id: id,
    nickname: nickname ?? this.nickname,
    avatarIndex: avatarIndex ?? this.avatarIndex,
  );

  @override
  bool operator ==(Object other) =>
      other is Player &&
      other.id == id &&
      other.nickname == nickname &&
      other.avatarIndex == avatarIndex;

  @override
  int get hashCode => Object.hash(id, nickname, avatarIndex);

  @override
  String toString() => 'Player($id, $nickname, avatar:$avatarIndex)';
}

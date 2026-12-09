/// How the group shares devices during a party.
enum PlayMode {
  /// One shared device, passed between players. Works offline.
  passThePhone(isAvailable: true),

  /// Each player joins a private room on their own phone over local Wi-Fi.
  everyoneHasAPhone(isAvailable: true);

  const PlayMode({required this.isAvailable});

  /// Whether this mode can be selected in the current build.
  final bool isAvailable;
}

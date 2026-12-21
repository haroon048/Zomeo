class GameRoomModel {
  final String title;
  final String game;
  final int hostId;
  final String status;
  final int players;
  final int heat;
  GameRoomModel({
    required this.title,
    required this.game,
    required this.hostId,
    required this.status,
    required this.players,
    this.heat = 0,
  });
}

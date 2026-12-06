class RoomModel {
  final String id;
  final String title;
  final int hostId;
  final String category;
  final int online;
  final bool locked;
  final String hostLine;
  final bool isVideo;
  final int coins;
  RoomModel({required this.id, required this.title, required this.hostId, required this.category, required this.online, this.locked = false, this.hostLine = '', this.isVideo = false, this.coins = 0});
}

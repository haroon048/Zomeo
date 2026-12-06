class MomentModel {
  final int userId;
  final String text;
  final String timeAgo;
  final int likes;
  final int comments;
  final bool hasImage;
  final List<int> imageColors;
  bool liked;
  MomentModel({required this.userId, required this.text, required this.timeAgo, required this.likes, required this.comments, this.hasImage = false, this.imageColors = const [0xFFFF9A8B, 0xFFFF6A88], this.liked = false});
  MomentModel copy() => MomentModel(userId: userId, text: text, timeAgo: timeAgo, likes: likes, comments: comments, hasImage: hasImage, imageColors: imageColors, liked: liked);
}

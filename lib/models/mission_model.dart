class MissionModel {
  final String title;
  final int progress;
  final int target;
  final int reward;
  final bool claimed;
  MissionModel({
    required this.title,
    required this.progress,
    required this.target,
    required this.reward,
    this.claimed = false,
  });
  MissionModel copyWith({int? progress, bool? claimed}) => MissionModel(
    title: title,
    progress: progress ?? this.progress,
    target: target,
    reward: reward,
    claimed: claimed ?? this.claimed,
  );
}

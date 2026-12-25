// AgriVision NTB - Leaf Prediction
// Dugaan dari model AI untuk satu foto daun.

class Prediction {
  final String tag;

  /// 0-1
  final double probability;

  const Prediction({required this.tag, required this.probability});

  factory Prediction.fromJson(Map<String, dynamic> json) => Prediction(
    tag: json['tag'] as String,
    probability: (json['probability'] as num).toDouble(),
  );
}

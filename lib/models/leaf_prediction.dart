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

/// Everything the AI said about one photo.
class LeafAssessment {
  /// Empty when the photo is not clear.
  final List<Prediction> predictions;

  /// False for a whole plant, grain, fruit or a field. The share of damaged leaf
  /// cannot be measured there: ripe grain has the colour of a sick leaf.
  final bool isLeafCloseup;

  const LeafAssessment({required this.predictions, this.isLeafCloseup = true});

  factory LeafAssessment.fromJson(Map<String, dynamic> json) => LeafAssessment(
    predictions: [
      for (final item in json['predictions'] as List)
        Prediction.fromJson(item as Map<String, dynamic>),
    ],
    isLeafCloseup: json['leaf_closeup'] as bool? ?? true,
  );
}

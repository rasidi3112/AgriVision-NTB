// AgriVision NTB - Offline Advisor
// Menjawab pertanyaan dari ensiklopedia di dalam aplikasi, tanpa internet.

import '../models/disease.dart';
import '../models/pesticide.dart';

class OfflineAdvisor {
  const OfflineAdvisor._();

  static const _ignored = {
    'yang', 'dan', 'atau', 'saya', 'ini', 'itu', 'apa', 'pada', 'untuk', //
    'cara', 'bagaimana', 'tanaman', 'penyakit', 'obat', 'mengobati', 'kena',
    'the', 'and', 'how', 'what', 'plant', 'disease', 'treat', 'daun', 'leaf',
    'dengan', 'dari', 'kenapa', 'mengapa', 'kapan', 'berapa', 'waktu',
  };

  /// The best matching disease, or null when nothing fits the question.
  static Disease? findDisease(String question) {
    final words = _words(question).difference(_ignored);
    if (words.isEmpty) return null;

    Disease? best;
    var bestScore = 0;
    for (final disease in Disease.commonDiseases) {
      final names = _words('${disease.nameIndonesia} ${disease.name}');
      final plants = _words(disease.affectedPlants.join(' '));
      final nameHits = words.intersection(names.difference(plants)).length;
      if (nameHits == 0) continue;
      final score = nameHits * 3 + words.intersection(plants).length * 2;
      if (score > bestScore) {
        best = disease;
        bestScore = score;
      }
    }
    return best;
  }

  /// Advice from the encyclopedia. [scanned] is used when the question names no
  /// disease itself.
  static String? answer(String question, {Disease? scanned}) {
    final disease = findDisease(question) ?? scanned;
    if (disease == null) return null;

    final products = Pesticide.getByDisease(disease.id);
    final buffer = StringBuffer()
      ..writeln('${disease.nameIndonesia} (${disease.name})')
      ..writeln()
      ..writeln(disease.description)
      ..writeln()
      ..writeln('Gejala: ${disease.symptoms}')
      ..writeln()
      ..writeln('Penyebab: ${disease.causes}');
    if (products.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Produk di ensiklopedia untuk penyakit ini:');
      for (final product in products.take(4)) {
        buffer.writeln(
          '• ${product.brandName} (${product.activeIngredient}), '
          'masa tunggu panen ${product.harvestInterval} hari',
        );
      }
      buffer.writeln(
        'Ikuti dosis pada label kemasan dan pakai alat pelindung.',
      );
    }
    return buffer.toString().trim();
  }

  static Set<String> _words(String text) => text
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((word) => word.length > 2)
      .toSet();
}

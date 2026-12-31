import 'package:flutter/material.dart';
import '../services/weather_alert_service.dart';
import '../config/app_theme.dart';
import 'common_widgets.dart';

/// Widget card untuk single alert
class WeatherAlertCard extends StatelessWidget {
  final WeatherAlert alert;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  const WeatherAlertCard({
    super.key,
    required this.alert,
    this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(alert.id),
      direction: onDismiss != null
          ? DismissDirection.endToStart
          : DismissDirection.none,
      onDismissed: (_) => onDismiss?.call(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.dangerRed,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: alert.level.color.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with level indicator
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: alert.level.color.withValues(alpha: 0.1),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14),
                  ),
                ),
                child: Row(
                  children: [
                    // Level icon
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: alert.level.color.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        alert.level.icon,
                        color: alert.level.color,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Title
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: context.colors.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                alert.category.icon,
                                size: 12,
                                color: context.colors.muted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                alert.category.name,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: context.colors.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Level badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: alert.level.color,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        alert.level.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.message,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.muted,
                        height: 1.4,
                      ),
                    ),
                    // Affected plants
                    if (alert.affectedPlants.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: alert.affectedPlants.map((plant) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.greenTint,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: context.colors.line),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  plant,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: context.colors.green,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    // Action button
                    if (alert.actionText != null) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: onTap,
                          icon: Icon(Icons.arrow_forward, size: 16),
                          label: Text(alert.actionText!),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: alert.level.color,
                            side: BorderSide(color: alert.level.color),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Summary card untuk menampilkan ringkasan alerts
class WeatherAlertSummary extends StatelessWidget {
  final List<WeatherAlert> alerts;
  final VoidCallback? onViewAll;

  const WeatherAlertSummary({super.key, required this.alerts, this.onViewAll});

  @override
  Widget build(BuildContext context) {
    final counts = WeatherAlertService.countByLevel(alerts);
    final dangerCount = counts[AlertLevel.danger] ?? 0;
    final warningCount = counts[AlertLevel.warning] ?? 0;

    Color cardColor;
    IconData cardIcon;
    String cardTitle;
    String cardSubtitle;

    if (dangerCount > 0) {
      cardColor = context.colors.red;
      cardIcon = Icons.dangerous_rounded;
      cardTitle = '$dangerCount peringatan bahaya';
      cardSubtitle = 'Perlu tindakan segera';
    } else if (warningCount > 0) {
      cardColor = context.colors.amber;
      cardIcon = Icons.warning_amber_rounded;
      cardTitle = '$warningCount perlu perhatian';
      cardSubtitle = 'Pantau kondisi tanaman Anda';
    } else {
      cardColor = context.colors.green;
      cardIcon = Icons.check_circle_outline;
      cardTitle = 'Kondisi aman';
      cardSubtitle = 'Tidak ada peringatan saat ini';
    }

    return AppCard(
      onTap: onViewAll,
      child: Row(
        children: [
          Icon(cardIcon, color: cardColor, size: 30),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cardTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  cardSubtitle,
                  style: TextStyle(color: context.colors.muted, fontSize: 14),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: context.colors.muted),
        ],
      ),
    );
  }
}

/// Full-screen bottom sheet untuk list semua alerts
class WeatherAlertsSheet extends StatelessWidget {
  final List<WeatherAlert> alerts;

  const WeatherAlertsSheet({super.key, required this.alerts});

  static void show(BuildContext context, List<WeatherAlert> alerts) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => WeatherAlertsSheet(alerts: alerts),
    );
  }

  @override
  Widget build(BuildContext context) {
    final counts = WeatherAlertService.countByLevel(alerts);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.colors.line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Icon(
                  Icons.notifications_active,
                  color: context.colors.green,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Smart Weather Alerts',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${alerts.length} peringatan aktif',
                        style: TextStyle(
                          fontSize: 14,
                          color: context.colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          // Alert count summary
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildSummaryChip(
                  AlertLevel.danger.icon,
                  '${counts[AlertLevel.danger] ?? 0} Bahaya',
                  AlertLevel.danger.color,
                ),
                const SizedBox(width: 10),
                _buildSummaryChip(
                  AlertLevel.warning.icon,
                  '${counts[AlertLevel.warning] ?? 0} Perhatian',
                  AlertLevel.warning.color,
                ),
                const SizedBox(width: 10),
                _buildSummaryChip(
                  AlertLevel.info.icon,
                  '${counts[AlertLevel.info] ?? 0} Info',
                  AlertLevel.info.color,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          // Alerts list
          Expanded(
            child: alerts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 64,
                          color: context.colors.green,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Tidak ada peringatan',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: context.colors.text,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Kondisi cuaca aman untuk pertanian',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.colors.muted,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: alerts.length,
                    itemBuilder: (context, index) {
                      final alert = alerts[index];
                      return WeatherAlertCard(
                        alert: alert,
                        onTap: () => _handleAlertTap(context, alert),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryChip(IconData icon, String text, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleAlertTap(BuildContext context, WeatherAlert alert) {
    // Close the bottom sheet first
    Navigator.pop(context);

    // Show detailed prevention/action bottom sheet - TO THE POINT!
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _DiseasePreventionSheet(alert: alert),
    );
  }
}

/// Compact alert banner untuk home screen
class WeatherAlertBanner extends StatelessWidget {
  final WeatherAlert alert;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  const WeatherAlertBanner({
    super.key,
    required this.alert,
    this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: alert.level.color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: alert.level.color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(alert.level.icon, color: alert.level.color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: context.colors.muted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    alert.message,
                    style: TextStyle(fontSize: 11, color: context.colors.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onDismiss != null)
              GestureDetector(
                onTap: onDismiss,
                child: Icon(Icons.close, size: 18, color: context.colors.muted),
              )
            else
              Icon(Icons.chevron_right, size: 20, color: context.colors.muted),
          ],
        ),
      ),
    );
  }
}

/// Direct prevention info sheet - TO THE POINT!
class _DiseasePreventionSheet extends StatelessWidget {
  final WeatherAlert alert;

  const _DiseasePreventionSheet({required this.alert});

  @override
  Widget build(BuildContext context) {
    final prevention = _getPreventionData(alert.diseaseId ?? '');

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.colors.line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header with alert level color
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    alert.category == AlertCategory.disease
                        ? Icons.coronavirus
                        : alert.category.icon,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prevention['name'] ?? alert.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        alert.message,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Content - scrollable
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Affected Plants
                  if (alert.affectedPlants.isNotEmpty) ...[
                    _buildSection(
                      icon: Icons.eco,
                      title: 'Tanaman Terdampak',
                      color: context.colors.green,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: alert.affectedPlants.map((plant) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.greenTint,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: context.colors.line),
                            ),
                            child: Text(
                              plant,
                              style: TextStyle(
                                color: context.colors.green,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Symptoms
                  if (prevention['symptoms'] != null) ...[
                    _buildSection(
                      icon: Icons.search,
                      title: 'Gejala',
                      color: context.colors.amber,
                      child: Column(
                        children: (prevention['symptoms'] as List<String>)
                            .map(
                              (s) => _buildBulletPoint(
                                context,
                                s,
                                context.colors.amber,
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Prevention Steps
                  _buildSection(
                    icon: Icons.shield,
                    title: 'Langkah Pencegahan',
                    color: context.colors.green,
                    child: Column(
                      children: (prevention['prevention'] as List<String>)
                          .asMap()
                          .entries
                          .map(
                            (e) =>
                                _buildNumberedStep(context, e.key + 1, e.value),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Treatment
                  if (prevention['treatment'] != null) ...[
                    _buildSection(
                      icon: Icons.medical_services,
                      title: 'Pengobatan',
                      color: context.colors.green,
                      child: Column(
                        children: (prevention['treatment'] as List<String>)
                            .map(
                              (t) => _buildBulletPoint(
                                context,
                                t,
                                context.colors.green,
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Quick Tip
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.colors.amberTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.colors.line),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lightbulb,
                          color: context.colors.amber,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tips Cepat',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: context.colors.amber,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                prevention['quickTip'] ??
                                    alert.actionText ??
                                    'Pantau tanaman secara rutin.',
                                style: TextStyle(
                                  color: context.colors.amber,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          // Action Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.check_circle),
                label: const Text('Mengerti'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    required Color color,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }

  Widget _buildBulletPoint(BuildContext context, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: context.colors.muted, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberedStep(BuildContext context, int number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: context.colors.muted, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  /// Get prevention data based on disease ID
  Map<String, dynamic> _getPreventionData(String diseaseId) {
    final data = {
      'rice_blast': {
        'name': 'Penyakit Blas Padi',
        'symptoms': [
          'Bercak berbentuk belah ketupat pada daun',
          'Bercak berwarna abu-abu atau coklat',
          'Leher malai busuk dan patah',
        ],
        'prevention': [
          'Gunakan varietas padi tahan blas',
          'Atur jarak tanam yang tepat (25x25 cm)',
          'Hindari pemupukan nitrogen berlebihan',
          'Jaga sanitasi lahan dengan membersihkan jerami',
          'Pantau kelembaban dengan drainase yang baik',
        ],
        'treatment': [
          'Semprotkan fungisida berbahan aktif Tricyclazole',
          'Aplikasi fungisida pada pagi atau sore hari',
          'Ulangi penyemprotan setiap 7-10 hari jika perlu',
        ],
        'quickTip':
            'Segera cabut dan musnahkan tanaman terinfeksi berat untuk mencegah penyebaran.',
      },
      'corn_downy_mildew': {
        'name': 'Penyakit Bulai Jagung',
        'symptoms': [
          'Garis-garis putih/kuning sejajar tulang daun',
          'Daun menggulung dan kerdil',
          'Tanaman tidak berbuah atau tongkol kecil',
        ],
        'prevention': [
          'Gunakan benih jagung berlabel dan bersertifikat',
          'Tanam varietas toleran bulai',
          'Perlakukan benih dengan fungisida sebelum tanam',
          'Rotasi tanaman dengan non-serealia',
          'Eradikasi gulma inang di sekitar lahan',
        ],
        'treatment': [
          'Aplikasi fungisida Metalaxyl pada awal gejala',
          'Cabut tanaman terinfeksi berat',
          'Jangan menanam jagung di lahan yang sama 2 musim berturut',
        ],
        'quickTip':
            'Periksa tanaman setiap pagi saat embun - gejala bulai lebih jelas terlihat.',
      },
      'chili_anthracnose': {
        'name': 'Penyakit Antraknosa Cabai',
        'symptoms': [
          'Bercak cekung berwarna coklat pada buah',
          'Bercak membesar dengan titik hitam konsentris',
          'Buah busuk dan rontok prematur',
        ],
        'prevention': [
          'Gunakan benih sehat dan bebas penyakit',
          'Atur jarak tanam minimal 60x50 cm',
          'Hindari penyiraman dari atas (gunakan drip)',
          'Mulsa plastik untuk mencegah percikan tanah',
          'Panen buah matang tepat waktu',
        ],
        'treatment': [
          'Semprotkan fungisida Mankozeb atau Propineb',
          'Buang dan musnahkan buah terinfeksi',
          'Aplikasi setiap 5-7 hari saat musim hujan',
        ],
        'quickTip':
            'Jangan menyentuh tanaman sehat setelah memegang yang sakit tanpa cuci tangan!',
      },
      'onion_purple_blotch': {
        'name': 'Penyakit Bercak Ungu Bawang',
        'symptoms': [
          'Bercak lonjong berwarna ungu pada daun',
          'Bercak dengan zona konsentris',
          'Daun mengering dari ujung',
        ],
        'prevention': [
          'Rotasi tanaman minimal 2 tahun',
          'Gunakan bibit sehat dari umbi berkualitas',
          'Atur drainase yang baik',
          'Jarak tanam yang cukup untuk sirkulasi udara',
          'Hindari luka mekanis saat penyiangan',
        ],
        'treatment': [
          'Semprotkan fungisida Klorotalonil',
          'Aplikasi saat gejala awal muncul',
          'Kombinasi dengan Mankozeb untuk hasil lebih baik',
        ],
        'quickTip':
            'Panen saat cuaca cerah dan keringkan umbi sebelum penyimpanan.',
      },
    };

    // Default prevention for non-disease alerts or unknown diseases
    return data[diseaseId] ??
        {
          'name': alert.title,
          'symptoms': null,
          'prevention': [
            'Pantau kondisi cuaca secara rutin',
            'Periksa tanaman setiap pagi',
            'Jaga kebersihan lahan',
            'Gunakan pupuk seimbang',
            'Konsultasi dengan penyuluh pertanian',
          ],
          'treatment': null,
          'quickTip':
              alert.actionText ?? 'Tetap waspada dan pantau kondisi tanaman.',
        };
  }
}

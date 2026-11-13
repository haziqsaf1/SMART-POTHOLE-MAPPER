import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:http/http.dart' as http;

class ReportGenerator {
  static Future<void> generateAndPrintReport(
    Map<dynamic, dynamic> hazardData,
  ) async {
    final pdf = pw.Document();

    pw.MemoryImage? gmiLogo;
    try {
      final ByteData bytes = await rootBundle.load(
        'assets/images/gmi_logo.png',
      );
      gmiLogo = pw.MemoryImage(bytes.buffer.asUint8List());
    } catch (_) {}

    final List<Map<String, dynamic>> mediaList = [];
    var failedMediaCount = 0;
    if (hazardData['media'] is List) {
      for (var item in hazardData['media']) {
        if (item is Map) {
          final type = item['type']?.toString().toLowerCase() ?? '';
          if (type == 'video') continue;

          final url =
              item['thumbnail_url']?.toString() ??
              item['thumbnailUrl']?.toString() ??
              item['url']?.toString() ??
              '';
          final capturedAt = item['captured_at'];
          final timestamp =
              item['timestamp']?.toString() ??
              (capturedAt is int && capturedAt > 0
                  ? DateTime.fromMillisecondsSinceEpoch(
                      capturedAt,
                    ).toLocal().toString()
                  : '-');
          if (url.isNotEmpty) {
            try {
              final uri = Uri.parse(url);
              if (uri.scheme != 'http' && uri.scheme != 'https') {
                failedMediaCount++;
                continue;
              }
              final response = await http
                  .get(uri)
                  .timeout(const Duration(seconds: 20));
              if (response.statusCode == 200) {
                mediaList.add({
                  'image': pw.MemoryImage(response.bodyBytes),
                  'timestamp': timestamp,
                  'caption': item['caption']?.toString() ?? '',
                });
              } else {
                failedMediaCount++;
              }
            } on Exception {
              failedMediaCount++;
            }
          }
        }
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (gmiLogo != null)
                  pw.Image(gmiLogo, width: 80, height: 40)
                else
                  pw.Text(
                    'GMI',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue800,
                    ),
                  ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'German-Malaysian Institute (GMI)',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Facilities Maintenance & Asset Management Section',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 15),
            pw.Divider(thickness: 1, color: PdfColors.grey400),
            pw.SizedBox(height: 10),

            pw.Text(
              'Facilities Maintenance & Asset Management Report',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue800,
              ),
            ),
            pw.SizedBox(height: 15),

            pw.Text(
              '1. Facilities Maintenance Section',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 5),
            pw.Bullet(
              text:
                  'Maintenance Unit: Campus Infrastructure & Road Safety Maintenance',
            ),
            pw.Bullet(
              text:
                  'Inspection Scope: Campus Roadways, Walkways, and Drainage Zones',
            ),
            pw.Bullet(
              text:
                  'Report Status: ${(hazardData['status'] ?? 'Pending').toString().toUpperCase()}',
            ),
            pw.SizedBox(height: 10),

            pw.Text(
              '2. Assets & Facilities Management Section',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 5),
            pw.Bullet(
              text:
                  'Asset ID / Node: ${hazardData['device_id'] ?? 'GMI_IOT_NODE_01'}',
            ),
            pw.Bullet(
              text:
                  'Location Name: ${hazardData['location_name'] ?? hazardData['location'] ?? 'Unknown'}',
            ),
            pw.Bullet(
              text:
                  'Severity Level: ${(hazardData['severity'] ?? 'N/A').toString().toUpperCase()}',
            ),
            pw.SizedBox(height: 10),

            pw.Text(
              '3. Incident Summary & Metrics',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 5),
            pw.Bullet(
              text:
                  'Priority Score: ${hazardData['priority_score'] ?? hazardData['priority'] ?? 0} / 100',
            ),
            pw.Bullet(
              text:
                  'Dimensions: Depth ${hazardData['depth_cm'] ?? hazardData['depth'] ?? 0} cm | Width ${hazardData['width_cm'] ?? hazardData['width'] ?? 0} cm',
            ),
            pw.Bullet(
              text:
                  'Impact Vibration: ${hazardData['vibration_g'] ?? hazardData['vibration'] ?? 0} G',
            ),
            pw.SizedBox(height: 15),

            pw.Text(
              '4. Photographic Evidence & In-Progress Logs',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            mediaList.isEmpty
                ? pw.Text(
                    failedMediaCount > 0
                        ? 'Evidence photos could not be loaded.'
                        : 'No evidence photos attached.',
                    style: pw.TextStyle(color: PdfColors.grey700, fontSize: 10),
                  )
                : pw.GridView(
                    crossAxisCount: 2,
                    childAspectRatio: 1.2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    children: mediaList.map((media) {
                      return pw.Container(
                        padding: pw.EdgeInsets.all(6),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.grey400),
                          borderRadius: pw.BorderRadius.all(
                            pw.Radius.circular(8),
                          ),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Expanded(
                              child: pw.Center(
                                child: pw.Image(
                                  media['image'] as pw.MemoryImage,
                                  fit: pw.BoxFit.cover,
                                ),
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            if ((media['caption'] as String).isNotEmpty)
                              pw.Text(
                                media['caption'] as String,
                                style: pw.TextStyle(fontSize: 9),
                              ),
                            pw.Text(
                              'Captured: ${media['timestamp']}',
                              style: pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
            if (failedMediaCount > 0)
              pw.Padding(
                padding: pw.EdgeInsets.only(top: 6),
                child: pw.Text(
                  '$failedMediaCount evidence photo(s) could not be loaded.',
                  style: pw.TextStyle(color: PdfColors.grey700, fontSize: 9),
                ),
              ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }
}

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../calculator/models/calculation_snapshot_model.dart';
import '../../calculator/models/energy_activity_model.dart';
import '../../calculator/models/generator_activity_model.dart';
import '../../calculator/models/lpg_activity_model.dart';
import '../../calculator/models/paper_activity_model.dart';
import '../../calculator/models/solar_activity_model.dart';
import '../../calculator/models/tree_activity_model.dart';
import '../../calculator/models/vehicle_activity_model.dart';
import '../../calculator/models/waste_activity_model.dart';
import '../../calculator/services/calculator_engine.dart';
import '../../institutions/models/institution_model.dart';

class _PdfCol {
  final String label;
  final double flex;
  final bool alignRight;

  const _PdfCol(
    this.label, {
    this.flex = 1.0,
    this.alignRight = false,
  });
}

class PdfReportGenerator {
  static final PdfColor _primary = PdfColor.fromHex('#10B981');
  static final PdfColor _primaryDark = PdfColor.fromHex('#065F46');
  static final PdfColor _dark = PdfColor.fromHex('#0F172A');
  static final PdfColor _navyMuted = PdfColor.fromHex('#334155');
  static final PdfColor _textMuted = PdfColor.fromHex('#64748B');
  static final PdfColor _secondary = PdfColor.fromHex('#2563EB');
  static final PdfColor _scope1 = PdfColor.fromHex('#EA580C');
  static final PdfColor _danger = PdfColor.fromHex('#DC2626');
  static final PdfColor _stripeBg = PdfColor.fromHex('#F8FAFC');
  static final PdfColor _totalBg = PdfColor.fromHex('#E2E8F0');
  static final PdfColor _lightGreen = PdfColor.fromHex('#ECFDF5');
  static final PdfColor _borderColor = PdfColor.fromHex('#CBD5E1');

  /// Loads consistent Inter typography with automatic Helvetica fallback
  /// when running offline or in headless widget/unit tests.
  static Future<pw.ThemeData> _loadPdfTheme() async {
    try {
      final regular = await PdfGoogleFonts.interRegular();
      final bold = await PdfGoogleFonts.interBold();
      final italic = await PdfGoogleFonts.interItalic();
      final boldItalic = await PdfGoogleFonts.interBoldItalic();
      return pw.ThemeData.withFont(
        base: regular,
        bold: bold,
        italic: italic,
        boldItalic: boldItalic,
      );
    } catch (_) {
      return pw.ThemeData.withFont(
        base: pw.Font.helvetica(),
        bold: pw.Font.helveticaBold(),
        italic: pw.Font.helveticaOblique(),
        boldItalic: pw.Font.helveticaBoldOblique(),
      );
    }
  }

  /// Decodes raw PNG/JPEG or transcodes WebP/other raster logos into PNG
  /// bytes supported safely by `pw.MemoryImage`.
  static Future<pw.ImageProvider?> _decodeLogoImage(Uint8List? bytes) async {
    if (bytes == null || bytes.isEmpty) return null;
    final isPng = bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47;
    final isJpeg = bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;

    if (isPng || isJpeg) {
      try {
        return pw.MemoryImage(bytes);
      } catch (_) {
        return null;
      }
    }

    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final byteData =
          await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      if (byteData == null) return null;
      return pw.MemoryImage(byteData.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static String _initialsForInstitution(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'IN';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  /// Generates a complete multi-page audit PDF strictly from saved Supabase
  /// workspace records, uploaded institution logo, and Phase 7 `CalculationSnapshot`.
  static Future<Uint8List> generateFromWorkspaceSnapshot({
    required Institution institution,
    required ReportingPeriod period,
    required CalculationSnapshot snapshot,
    Uint8List? logoBytes,
    String? generatedByLabel,
    String? reportStatusLabel,
    int evidenceAttachmentCount = 0,
    List<VehicleActivity> vehicles = const [],
    List<EnergyActivity> energy = const [],
    List<GeneratorActivity> generators = const [],
    List<LpgActivity> lpg = const [],
    List<PaperActivity> paper = const [],
    List<SolarActivity> solar = const [],
    List<TreeActivity> trees = const [],
    List<WasteActivity> waste = const [],
  }) async {
    final theme = await _loadPdfTheme();
    final logoImage = await _decodeLogoImage(logoBytes);

    final pdf = pw.Document(
      theme: theme,
      title: '${institution.name} - Carbon Audit Report (${period.name})',
      author: institution.name,
      creator: 'CarbonTrack Institutional Platform',
    );

    final now = DateTime.now();
    final dateStr = DateFormat('MMMM dd, yyyy').format(now);
    final periodFmt = DateFormat('MMM dd, yyyy');
    final monthFmt = DateFormat('MMM yyyy');
    final periodRange =
        '${period.name} (${periodFmt.format(period.startDate)} - ${periodFmt.format(period.endDate)})';

    final grossTons = snapshot.grossTons;
    final grossDiv = grossTons > 0 ? grossTons : 1.0;

    final fullAddress = [
      institution.address,
      institution.city,
      institution.state,
      institution.pincode,
      institution.country,
    ].map((e) => e.trim()).where((e) => e.isNotEmpty).join(', ');

    final contactParts = [
      if (institution.contactEmail.trim().isNotEmpty)
        institution.contactEmail.trim(),
      if (institution.contactPhone.trim().isNotEmpty)
        institution.contactPhone.trim(),
      if (institution.website != null && institution.website!.trim().isNotEmpty)
        institution.website!.trim(),
    ];
    final contactLine = contactParts.join('  |  ');

    final statusDisplay =
        (reportStatusLabel ?? period.status).trim().toUpperCase();

    // ------------------------------------------------------------------------
    // Page 1: Institution-Branded Executive Carbon Footprint Statement
    // ------------------------------------------------------------------------
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Institution Masthead (Logo + Official Institution Name + Compliance Badges)
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        _buildLogoBadge(
                          logoImage: logoImage,
                          initials: _initialsForInstitution(institution.name),
                          size: 56,
                        ),
                        pw.SizedBox(width: 12),
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                institution.name,
                                style: pw.TextStyle(
                                  fontSize: 16,
                                  fontWeight: pw.FontWeight.bold,
                                  color: _dark,
                                ),
                              ),
                              pw.SizedBox(height: 2),
                              pw.Text(
                                '${institution.institutionType.toUpperCase()}  |  ${fullAddress.isNotEmpty ? fullAddress : institution.locationLabel}',
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  color: _navyMuted,
                                ),
                                maxLines: 2,
                              ),
                              if (contactLine.isNotEmpty) ...[
                                pw.SizedBox(height: 1.5),
                                pw.Text(
                                  contactLine,
                                  style: pw.TextStyle(
                                    fontSize: 7.5,
                                    color: _textMuted,
                                  ),
                                  maxLines: 1,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: pw.BoxDecoration(
                          color: _primaryDark,
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text(
                          'ISO 14064-1 & GHG PROTOCOL',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 7.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: pw.BoxDecoration(
                          color: _dark,
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text(
                          statusDisplay,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 7.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 12),

              // Official Report Banner
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: pw.BoxDecoration(
                  color: _dark,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'GREENHOUSE GAS INVENTORY & CARBON AUDIT REPORT',
                          style: pw.TextStyle(
                            color: PdfColor.fromHex('#34D399'),
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Reporting Period: $periodRange',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'Report Date: $dateStr',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 8,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Evidence Attached: $evidenceAttachmentCount file(s)',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 7.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),

              // Institutional Profile & Organizational Boundary Grid
              _buildSectionHeading('Institutional Profile & Boundary', _dark),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: _stripeBg,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _borderColor, width: 0.6),
                ),
                child: pw.Column(
                  children: [
                    pw.Row(
                      children: [
                        _buildMetaCell('Students', '${institution.studentCount ?? 0}'),
                        _buildMetaCell('Faculty & Staff', '${institution.facultyCount ?? 0}'),
                        _buildMetaCell('Total Headcount', '${institution.totalPopulation ?? 0}'),
                        _buildMetaCell(
                          'Built-Up Area',
                          '${(institution.builtUpArea ?? 0).toStringAsFixed(0)} m2',
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 7),
                    pw.Row(
                      children: [
                        _buildMetaCell(
                          'Campus Land Area',
                          '${(institution.campusArea ?? 0).toStringAsFixed(1)} acres',
                        ),
                        _buildMetaCell('Period Status', period.status.toUpperCase()),
                        _buildMetaCell('Factor Version', snapshot.factorVersion),
                        _buildMetaCell('Calc Engine', snapshot.calculationVersion),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),

              // Net Carbon Balance Strip
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: pw.BoxDecoration(
                  color: _lightGreen,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _primary, width: 0.8),
                ),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      child: _buildPdfHeroStat(
                        'GROSS EMISSIONS',
                        '${snapshot.grossTons.toStringAsFixed(3)} tCO2e',
                        _danger,
                      ),
                    ),
                    pw.Container(width: 0.6, height: 30, color: _borderColor),
                    pw.Expanded(
                      child: _buildPdfHeroStat(
                        'CLEAN OFFSETS & SINKS',
                        '-${snapshot.offsetsTons.toStringAsFixed(3)} tCO2e',
                        _primaryDark,
                      ),
                    ),
                    pw.Container(width: 0.6, height: 30, color: _borderColor),
                    pw.Expanded(
                      child: _buildPdfHeroStat(
                        snapshot.isCarbonNegative
                            ? 'NET CARBON SINK'
                            : 'NET CARBON FOOTPRINT',
                        '${snapshot.netTons.toStringAsFixed(3)} tCO2e',
                        _dark,
                        isHighlight: true,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),

              // Intensity Metrics
              _buildSectionHeading('Operational Carbon Intensity Metrics', _secondary),
              pw.SizedBox(height: 6),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: _buildPdfMetricTile(
                      'Per-Capita Emissions',
                      '${snapshot.perCapitaTons.toStringAsFixed(3)} tCO2e / person',
                      'Based on ${institution.totalPopulation ?? 0} total occupants',
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: _buildPdfMetricTile(
                      'Building Spatial Intensity',
                      '${snapshot.perSqmKg.toStringAsFixed(2)} kgCO2e / m2',
                      'Built-up floor area: ${(institution.builtUpArea ?? 0).toStringAsFixed(0)} m2',
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: _buildPdfMetricTile(
                      'Net Offset Coverage',
                      grossTons > 0
                          ? '${((snapshot.offsetsTons / grossTons) * 100).toStringAsFixed(1)}% offset'
                          : '0.0% offset',
                      'Solar, tree canopy & waste diversion',
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),

              // Scope Summary Table (Uniform Column Widths & Styling)
              _buildSectionHeading('GHG Protocol Scope Itemization', _dark),
              pw.SizedBox(height: 6),
              _buildStyledTable(
                columns: const [
                  _PdfCol('Reporting Scope', flex: 1.4),
                  _PdfCol('Included Inventory Sources', flex: 2.9),
                  _PdfCol('Emissions (tCO2e)', flex: 1.1, alignRight: true),
                  _PdfCol('Gross Share', flex: 0.9, alignRight: true),
                ],
                rows: [
                  [
                    'Scope 1 (Direct)',
                    'Backup Generators, Dining LPG Kitchens, Fleet Fuel, Natural Gas',
                    snapshot.scope1Tons.toStringAsFixed(3),
                    '${((snapshot.scope1Tons / grossDiv) * 100).toStringAsFixed(1)}%',
                  ],
                  [
                    'Scope 2 (Electricity)',
                    'Purchased Grid Electricity, Coal Power, Institutional EVs',
                    snapshot.scope2Tons.toStringAsFixed(3),
                    '${((snapshot.scope2Tons / grossDiv) * 100).toStringAsFixed(1)}%',
                  ],
                  [
                    'Scope 3 (Indirect)',
                    'Commuter Fleet, Departmental Paper & Student Headcount Baseline',
                    snapshot.scope3Tons.toStringAsFixed(3),
                    '${((snapshot.scope3Tons / grossDiv) * 100).toStringAsFixed(1)}%',
                  ],
                ],
                totalRow: [
                  'Total Gross Footprint',
                  'All Operational Scopes (Scope 1 + Scope 2 + Scope 3)',
                  snapshot.grossTons.toStringAsFixed(3),
                  '100.0%',
                ],
              ),

              pw.Spacer(),

              // Verification Sign-off Footer
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: pw.BoxDecoration(
                  color: _stripeBg,
                  border: pw.Border.all(color: _primaryDark, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          snapshot.id != null
                              ? 'VERIFIED CALCULATION SNAPSHOT TRACEABILITY'
                              : 'LIVE INVENTORY REPORT PREVIEW',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: _primaryDark,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Factors: ${snapshot.factorVersion}  |  Engine: ${snapshot.calculationVersion}${snapshot.id != null ? '  |  Snapshot: ${snapshot.id!.substring(0, 8)}' : ''}',
                          style: pw.TextStyle(fontSize: 7.5, color: _navyMuted),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'Prepared By: ${generatedByLabel ?? 'Authorized Institution Member'}',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: _dark,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Generated: $dateStr  |  CarbonTrack Platform',
                          style: pw.TextStyle(fontSize: 7.5, color: _textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    // ------------------------------------------------------------------------
    // Pages 2+: Detailed Category Summaries, Monthly Timeline & Itemized Ledgers
    // ------------------------------------------------------------------------
    final totalTrees = trees.fold<int>(0, (sum, t) => sum + t.treeCount);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (pw.Context ctx) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.only(bottom: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: _borderColor, width: 0.7),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Row(
                children: [
                  if (logoImage != null) ...[
                    pw.Container(
                      width: 20,
                      height: 20,
                      margin: const pw.EdgeInsets.only(right: 7),
                      child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                    ),
                  ],
                  pw.Text(
                    institution.name,
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: _dark,
                    ),
                  ),
                ],
              ),
              pw.Text(
                '${period.name}  |  Audited Activity Schedules',
                style: pw.TextStyle(fontSize: 8, color: _textMuted),
              ),
            ],
          ),
        ),
        footer: (pw.Context ctx) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _borderColor, width: 0.5),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${institution.name}  |  ISO 14064-1 & GHG Protocol  |  ${snapshot.factorVersion}',
                style: pw.TextStyle(fontSize: 7.5, color: _textMuted),
              ),
              pw.Text(
                'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                style: pw.TextStyle(
                  fontSize: 7.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _navyMuted,
                ),
              ),
            ],
          ),
        ),
        build: (pw.Context context) => [
          // Section 1: Gross Emission Categories Summary
          _buildSectionHeading('1. Gross Emission Sources Summary', _secondary),
          pw.SizedBox(height: 6),
          _buildStyledTable(
            columns: const [
              _PdfCol('Emission Category', flex: 2.8),
              _PdfCol('Records', flex: 1.0),
              _PdfCol('GHG Scope', flex: 1.1),
              _PdfCol('Total (tCO2e)', flex: 1.1, alignRight: true),
              _PdfCol('Share %', flex: 0.9, alignRight: true),
            ],
            rows: [
              [
                'Campus Vehicles & Fleet',
                '${vehicles.length} entries',
                'S1 / S2 / S3',
                snapshot.vehicleTons.toStringAsFixed(3),
                '${((snapshot.vehicleTons / grossDiv) * 100).toStringAsFixed(1)}%',
              ],
              [
                'Electricity & Energy Meters',
                '${energy.length} entries',
                'Scope 1 & 2',
                snapshot.energyTons.toStringAsFixed(3),
                '${((snapshot.energyTons / grossDiv) * 100).toStringAsFixed(1)}%',
              ],
              [
                'Backup Diesel / Gas Generators',
                '${generators.length} entries',
                'Scope 1',
                snapshot.generatorTons.toStringAsFixed(3),
                '${((snapshot.generatorTons / grossDiv) * 100).toStringAsFixed(1)}%',
              ],
              [
                'Dining Hall & Kitchen LPG',
                '${lpg.length} entries',
                'Scope 1',
                snapshot.lpgTons.toStringAsFixed(3),
                '${((snapshot.lpgTons / grossDiv) * 100).toStringAsFixed(1)}%',
              ],
              [
                snapshot.includeStudentPaperBaseline
                    ? 'Academic Paper (Dept ${snapshot.paperDeptTons.toStringAsFixed(2)}t + Baseline ${snapshot.paperStudentBaselineTons.toStringAsFixed(2)}t)'
                    : 'Academic & Admin Paper (Department Logs Only)',
                '${paper.length} logs',
                'Scope 3',
                snapshot.paperTons.toStringAsFixed(3),
                '${((snapshot.paperTons / grossDiv) * 100).toStringAsFixed(1)}%',
              ],
            ],
            totalRow: [
              'Total Gross Emissions',
              '-',
              'S1 + S2 + S3',
              snapshot.grossTons.toStringAsFixed(3),
              '100.0%',
            ],
          ),
          pw.SizedBox(height: 16),

          // Section 2: Clean Offsets & Sequestration Summary
          _buildSectionHeading('2. Clean Offsets & Ecological Sinks', _primaryDark),
          pw.SizedBox(height: 6),
          _buildStyledTable(
            columns: const [
              _PdfCol('Offset Mechanism', flex: 2.0),
              _PdfCol('Installed / Logged Volume', flex: 2.0),
              _PdfCol('Emission / Sink Factor', flex: 1.9),
              _PdfCol('Offset (tCO2e)', flex: 1.1, alignRight: true),
            ],
            rows: [
              [
                'Solar Rooftop PV Generation',
                '${solar.length} monthly logs',
                '0.792 kg CO2e/kWh (CEA Grid)',
                '-${snapshot.solarOffsetTons.toStringAsFixed(3)}',
              ],
              [
                'Native Tree Canopy Sink',
                '$totalTrees trees (${trees.length} groves)',
                'Botanical rate (2.5 - 62.5 kg/yr)',
                '-${snapshot.treeSinkTons.toStringAsFixed(3)}',
              ],
              [
                'Waste Recycling & Composting',
                '${waste.length} material logs',
                'EPA WARM / Material Credit',
                '-${snapshot.wasteOffsetTons.toStringAsFixed(3)}',
              ],
            ],
            totalRow: [
              'Total Clean Offsets & Sinks',
              '-',
              'Verified Carbon Reductions',
              '-${snapshot.offsetsTons.toStringAsFixed(3)}',
            ],
            totalIsGreen: true,
          ),

          // Section 3: Monthly Emissions Breakdown
          if (snapshot.monthlySeries.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildSectionHeading('3. Monthly Emissions & Offset Timeline', _dark),
            pw.SizedBox(height: 6),
            _buildStyledTable(
              columns: const [
                _PdfCol('Month', flex: 1.2),
                _PdfCol('Scope 1 (t)', flex: 1.0, alignRight: true),
                _PdfCol('Scope 2 (t)', flex: 1.0, alignRight: true),
                _PdfCol('Scope 3 (t)', flex: 1.0, alignRight: true),
                _PdfCol('Gross (t)', flex: 1.0, alignRight: true),
                _PdfCol('Offsets (t)', flex: 1.0, alignRight: true),
                _PdfCol('Net (t)', flex: 1.0, alignRight: true),
              ],
              rows: [
                for (final pt in snapshot.monthlySeries)
                  [
                    monthFmt.format(pt.month),
                    (pt.scope1Kg / 1000).toStringAsFixed(3),
                    (pt.scope2Kg / 1000).toStringAsFixed(3),
                    (pt.scope3Kg / 1000).toStringAsFixed(3),
                    pt.grossTons.toStringAsFixed(3),
                    '-${pt.offsetTons.toStringAsFixed(3)}',
                    pt.netTons.toStringAsFixed(3),
                  ],
              ],
            ),
          ],

          // Section 4A: Vehicles
          if (vehicles.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildSectionHeading('4A. Fleet & Vehicle Activity Ledger (${vehicles.length})', _scope1),
            pw.SizedBox(height: 6),
            _buildStyledTable(
              columns: const [
                _PdfCol('Month', flex: 1.0),
                _PdfCol('Vehicle / Fuel', flex: 1.7),
                _PdfCol('Ownership (Scope)', flex: 1.9),
                _PdfCol('Usage (Units x km x Days)', flex: 1.6),
                _PdfCol('CO2e (t)', flex: 0.9, alignRight: true),
              ],
              rows: [
                for (final v in vehicles)
                  [
                    monthFmt.format(v.reportingMonth),
                    '${v.vehicleType.toUpperCase()} (${v.fuelType})',
                    '${v.ownershipType} (${v.scope})',
                    '${v.vehicleCount} x ${v.distanceKmPerDay.toStringAsFixed(0)} km x ${v.operatingDaysPerMonth} d',
                    v.monthlyTons.toStringAsFixed(3),
                  ],
              ],
              totalRow: [
                'Subtotal (${vehicles.length} logs)',
                '',
                '',
                '',
                snapshot.vehicleTons.toStringAsFixed(3),
              ],
            ),
          ],

          // Section 4B: Energy
          if (energy.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildSectionHeading('4B. Electricity & Energy Ledger (${energy.length})', _secondary),
            pw.SizedBox(height: 6),
            _buildStyledTable(
              columns: const [
                _PdfCol('Month', flex: 1.0),
                _PdfCol('Meter Number & Source', flex: 2.4),
                _PdfCol('Scope', flex: 1.0),
                _PdfCol('Usage (kWh)', flex: 1.2, alignRight: true),
                _PdfCol('CO2e (t)', flex: 0.9, alignRight: true),
              ],
              rows: [
                for (final e in energy)
                  [
                    monthFmt.format(e.reportingMonth),
                    '${e.meterNumber} (${e.energySource})',
                    e.scope,
                    e.monthlyConsumptionKwh.toStringAsFixed(1),
                    e.monthlyTons.toStringAsFixed(3),
                  ],
              ],
              totalRow: [
                'Subtotal (${energy.length} logs)',
                '',
                '',
                energy
                    .fold<double>(0, (s, e) => s + e.monthlyConsumptionKwh)
                    .toStringAsFixed(1),
                snapshot.energyTons.toStringAsFixed(3),
              ],
            ),
          ],

          // Section 4C: Generators
          if (generators.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildSectionHeading('4C. Backup Generators Ledger (${generators.length})', _scope1),
            pw.SizedBox(height: 6),
            _buildStyledTable(
              columns: const [
                _PdfCol('Month', flex: 1.0),
                _PdfCol('Generator Unit', flex: 2.0),
                _PdfCol('Fuel Type', flex: 1.2),
                _PdfCol('Fuel (Litres)', flex: 1.2, alignRight: true),
                _PdfCol('CO2e (t)', flex: 0.9, alignRight: true),
              ],
              rows: [
                for (final g in generators)
                  [
                    monthFmt.format(g.reportingMonth),
                    g.generatorType,
                    g.fuelType.toUpperCase(),
                    g.monthlyFuelConsumptionLitres.toStringAsFixed(1),
                    g.monthlyTons.toStringAsFixed(3),
                  ],
              ],
              totalRow: [
                'Subtotal (${generators.length} logs)',
                '',
                '',
                generators
                    .fold<double>(0, (s, g) => s + g.monthlyFuelConsumptionLitres)
                    .toStringAsFixed(1),
                snapshot.generatorTons.toStringAsFixed(3),
              ],
            ),
          ],

          // Section 4D: LPG
          if (lpg.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildSectionHeading('4D. Dining Hall & Kitchen LPG Ledger (${lpg.length})', _scope1),
            pw.SizedBox(height: 6),
            _buildStyledTable(
              columns: const [
                _PdfCol('Month', flex: 1.0),
                _PdfCol('Kitchen / Location', flex: 1.8),
                _PdfCol('Cylinders x Weight', flex: 1.6),
                _PdfCol('Total LPG (kg)', flex: 1.1, alignRight: true),
                _PdfCol('CO2e (t)', flex: 0.9, alignRight: true),
              ],
              rows: [
                for (final l in lpg)
                  [
                    monthFmt.format(l.reportingMonth),
                    l.displayLocation,
                    '${l.cylinderCount.toStringAsFixed(1)} x ${l.cylinderWeightKg.toStringAsFixed(1)} kg',
                    l.totalLpgKg.toStringAsFixed(1),
                    l.monthlyTons.toStringAsFixed(3),
                  ],
              ],
              totalRow: [
                'Subtotal (${lpg.length} logs)',
                '',
                '',
                lpg
                    .fold<double>(0, (s, l) => s + l.totalLpgKg)
                    .toStringAsFixed(1),
                snapshot.lpgTons.toStringAsFixed(3),
              ],
            ),
          ],

          // Section 4E: Paper
          if (paper.isNotEmpty || snapshot.includeStudentPaperBaseline) ...[
            pw.SizedBox(height: 16),
            _buildSectionHeading('4E. Academic & Administrative Paper Ledger', _secondary),
            pw.SizedBox(height: 6),
            if (snapshot.includeStudentPaperBaseline &&
                (institution.studentCount ?? 0) > 0)
              pw.Container(
                width: double.infinity,
                margin: const pw.EdgeInsets.only(bottom: 6),
                padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: _stripeBg,
                  border: pw.Border.all(color: _borderColor, width: 0.5),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  'Student Headcount Paper Baseline: ${institution.studentCount} students x 0.75 kg/student/yr x 3.591 = ${snapshot.paperStudentBaselineTons.toStringAsFixed(3)} tCO2e',
                  style: pw.TextStyle(fontSize: 8, color: _navyMuted),
                ),
              ),
            if (paper.isNotEmpty)
              _buildStyledTable(
                columns: const [
                  _PdfCol('Month', flex: 1.0),
                  _PdfCol('Department / Office', flex: 1.9),
                  _PdfCol('Reams x Weight', flex: 1.5),
                  _PdfCol('Paper (kg)', flex: 1.1, alignRight: true),
                  _PdfCol('CO2e (t)', flex: 0.9, alignRight: true),
                ],
                rows: [
                  for (final p in paper)
                    [
                      monthFmt.format(p.reportingMonth),
                      p.departmentName,
                      '${p.reamCount.toStringAsFixed(1)} x ${p.reamWeightKg.toStringAsFixed(1)} kg',
                      p.totalKg.toStringAsFixed(1),
                      p.monthlyTons.toStringAsFixed(3),
                    ],
                ],
                totalRow: [
                  'Departmental Paper Subtotal',
                  '',
                  '',
                  paper
                      .fold<double>(0, (s, p) => s + p.totalKg)
                      .toStringAsFixed(1),
                  snapshot.paperDeptTons.toStringAsFixed(3),
                ],
              ),
          ],

          // Section 4F: Offsets Breakdown
          if (solar.isNotEmpty || trees.isNotEmpty || waste.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildSectionHeading('4F. Clean Offset & Ecological Sink Schedules', _primaryDark),
            pw.SizedBox(height: 6),
            if (solar.isNotEmpty) ...[
              pw.Text(
                'Solar PV Generation Logs',
                style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: _dark),
              ),
              pw.SizedBox(height: 4),
              _buildStyledTable(
                columns: const [
                  _PdfCol('Month', flex: 1.0),
                  _PdfCol('Solar Array Name', flex: 2.2),
                  _PdfCol('Capacity (kW)', flex: 1.1, alignRight: true),
                  _PdfCol('Gen (kWh)', flex: 1.1, alignRight: true),
                  _PdfCol('Offset (tCO2e)', flex: 1.1, alignRight: true),
                ],
                rows: [
                  for (final s in solar)
                    [
                      monthFmt.format(s.reportingMonth),
                      s.arrayName,
                      s.capacityKw.toStringAsFixed(1),
                      s.monthlyGenerationKwh.toStringAsFixed(0),
                      '-${s.monthlyOffsetTons.toStringAsFixed(3)}',
                    ],
                ],
                totalRow: [
                  'Solar Subtotal',
                  '',
                  '',
                  solar
                      .fold<double>(0, (sum, s) => sum + s.monthlyGenerationKwh)
                      .toStringAsFixed(0),
                  '-${snapshot.solarOffsetTons.toStringAsFixed(3)}',
                ],
                totalIsGreen: true,
              ),
              pw.SizedBox(height: 10),
            ],
            if (trees.isNotEmpty) ...[
              pw.Text(
                'Native Tree Groves Inventory',
                style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: _dark),
              ),
              pw.SizedBox(height: 4),
              _buildStyledTable(
                columns: const [
                  _PdfCol('Tree Species', flex: 2.4),
                  _PdfCol('Mature Count', flex: 1.2, alignRight: true),
                  _PdfCol('Rate (kg/tree/yr)', flex: 1.3, alignRight: true),
                  _PdfCol('Annual Sink (tCO2e)', flex: 1.3, alignRight: true),
                ],
                rows: [
                  for (final t in trees)
                    [
                      t.displaySpecies,
                      '${t.treeCount}',
                      t.absorptionRateKg.toStringAsFixed(1),
                      '-${t.annualOffsetTons.toStringAsFixed(3)}',
                    ],
                ],
                totalRow: [
                  'Canopy Subtotal',
                  '$totalTrees',
                  '',
                  '-${snapshot.treeSinkTons.toStringAsFixed(3)}',
                ],
                totalIsGreen: true,
              ),
              pw.SizedBox(height: 10),
            ],
            if (waste.isNotEmpty) ...[
              pw.Text(
                'Waste Recycling & Diversion Streams',
                style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: _dark),
              ),
              pw.SizedBox(height: 4),
              _buildStyledTable(
                columns: const [
                  _PdfCol('Month', flex: 1.0),
                  _PdfCol('Material Stream', flex: 2.2),
                  _PdfCol('Recycled (kg)', flex: 1.1, alignRight: true),
                  _PdfCol('Factor', flex: 0.9, alignRight: true),
                  _PdfCol('Avoided (tCO2e)', flex: 1.1, alignRight: true),
                ],
                rows: [
                  for (final w in waste)
                    [
                      monthFmt.format(w.reportingMonth),
                      w.displayMaterial,
                      w.monthlyRecycledKg.toStringAsFixed(1),
                      w.factor.toStringAsFixed(2),
                      '-${w.monthlyOffsetTons.toStringAsFixed(3)}',
                    ],
                ],
                totalRow: [
                  'Recycling Subtotal',
                  '',
                  waste
                      .fold<double>(0, (s, w) => s + w.monthlyRecycledKg)
                      .toStringAsFixed(1),
                  '',
                  '-${snapshot.wasteOffsetTons.toStringAsFixed(3)}',
                ],
                totalIsGreen: true,
              ),
            ],
          ],

          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: _lightGreen,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: _primary, width: 0.7),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Methodological Disclosures & Audit Notes',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: _primaryDark,
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Bullet(
                  text:
                      'Unfloored mathematical net balance preserves net carbon sink surpluses (${snapshot.netTons.toStringAsFixed(3)} tCO2e).',
                  style: const pw.TextStyle(fontSize: 8),
                ),
                pw.Bullet(
                  text:
                      'Backup generator direct fuel combustion (Scope 1) is accounted separately from purchased grid electricity (Scope 2).',
                  style: const pw.TextStyle(fontSize: 8),
                ),
                pw.Bullet(
                  text:
                      'LPG direct combustion applies the verified single factor 2.988 kg CO2e/kg LPG; Student paper baseline: ${snapshot.includeStudentPaperBaseline ? 'Included' : 'Excluded'}.',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Guest preview generator (used strictly when logged out).
  static Future<Uint8List> generateAccreditedReport(CalculatorEngine engine) async {
    final theme = await _loadPdfTheme();
    final profile = engine.profile;
    final pdf = pw.Document(
      theme: theme,
      title: '${profile.name} - Carbon Audit Preview',
      author: profile.name,
      creator: 'CarbonTrack Institutional Platform',
    );
    final now = DateTime.now();
    final dateStr = DateFormat('MMMM dd, yyyy').format(now);
    final periodStr = 'Preview Mode (${DateFormat('yyyy').format(now)})';
    final grossDiv = engine.grossTons > 0 ? engine.grossTons : 1.0;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Expanded(
                    child: pw.Row(
                      children: [
                        _buildLogoBadge(
                          logoImage: null,
                          initials: _initialsForInstitution(profile.name),
                          size: 54,
                        ),
                        pw.SizedBox(width: 12),
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                profile.name,
                                style: pw.TextStyle(
                                  fontSize: 16,
                                  fontWeight: pw.FontWeight.bold,
                                  color: _dark,
                                ),
                              ),
                              pw.SizedBox(height: 2),
                              pw.Text(
                                '${profile.address}  |  $periodStr',
                                style: pw.TextStyle(fontSize: 8, color: _navyMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: pw.BoxDecoration(
                      color: _primaryDark,
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Text(
                      'ISO 14064-1 & GHG PROTOCOL',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 7.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 16),
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: _lightGreen,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _primary, width: 0.8),
                ),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      child: _buildPdfHeroStat(
                        'GROSS EMISSIONS',
                        '${engine.grossTons.toStringAsFixed(3)} tCO2e',
                        _danger,
                      ),
                    ),
                    pw.Expanded(
                      child: _buildPdfHeroStat(
                        'CLEAN OFFSETS',
                        '-${engine.totalCleanOffsetsTons.toStringAsFixed(3)} tCO2e',
                        _primaryDark,
                      ),
                    ),
                    pw.Expanded(
                      child: _buildPdfHeroStat(
                        'NET CARBON FOOTPRINT',
                        '${engine.netTons.toStringAsFixed(3)} tCO2e',
                        _dark,
                        isHighlight: true,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),
              _buildSectionHeading('Operational Carbon Intensity', _secondary),
              pw.SizedBox(height: 6),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: _buildPdfMetricTile(
                      'Per-Capita Carbon',
                      '${engine.perCapitaTons.toStringAsFixed(3)} tCO2e / person',
                      'Population: ${profile.totalPopulation}',
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: _buildPdfMetricTile(
                      'Spatial Intensity',
                      '${engine.perSqmKg.toStringAsFixed(2)} kgCO2e / m2',
                      'Built Area: ${profile.builtUpAreaSqm.toStringAsFixed(0)} m2',
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: _buildPdfMetricTile(
                      'Campus Area Scale',
                      '${profile.campusAreaAcres.toStringAsFixed(1)} acres',
                      'Elevation: ${profile.elevation} m',
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 16),
              _buildSectionHeading('GHG Protocol Scope Itemization', _dark),
              pw.SizedBox(height: 6),
              _buildStyledTable(
                columns: const [
                  _PdfCol('Reporting Scope', flex: 1.4),
                  _PdfCol('Primary Sources', flex: 2.9),
                  _PdfCol('Emissions (tCO2e)', flex: 1.1, alignRight: true),
                  _PdfCol('Gross Share', flex: 0.9, alignRight: true),
                ],
                rows: [
                  [
                    'Scope 1 (Direct)',
                    'Generators, LPG Kitchens, Institutional Fleet',
                    engine.totalScope1Tons.toStringAsFixed(3),
                    '${((engine.totalScope1Tons / grossDiv) * 100).toStringAsFixed(1)}%',
                  ],
                  [
                    'Scope 2 (Electricity)',
                    'Purchased Grid Power (CEA Baseline)',
                    engine.totalScope2Tons.toStringAsFixed(3),
                    '${((engine.totalScope2Tons / grossDiv) * 100).toStringAsFixed(1)}%',
                  ],
                  [
                    'Scope 3 (Indirect)',
                    'Staff/Student Commuter Vehicles, Academic Paper',
                    engine.totalScope3Tons.toStringAsFixed(3),
                    '${((engine.totalScope3Tons / grossDiv) * 100).toStringAsFixed(1)}%',
                  ],
                ],
                totalRow: [
                  'Total Gross Footprint',
                  'All Operational Scopes',
                  engine.grossTons.toStringAsFixed(3),
                  '100.0%',
                ],
              ),
              pw.Spacer(),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: _stripeBg,
                  border: pw.Border.all(color: _primaryDark, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'GUEST PREVIEW MODE  |  Sign in to save verified institution snapshots',
                      style: pw.TextStyle(fontSize: 8, color: _navyMuted),
                    ),
                    pw.Text(
                      'Date: $dateStr',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: _dark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) => [
          _buildSectionHeading('Clean Carbon Offsets & Ecological Sinks', _primaryDark),
          pw.SizedBox(height: 6),
          _buildStyledTable(
            columns: const [
              _PdfCol('Offset Mechanism', flex: 2.0),
              _PdfCol('Quantity / Capacity', flex: 2.0),
              _PdfCol('Factor Applied', flex: 1.9),
              _PdfCol('Annual Sink (tCO2e)', flex: 1.1, alignRight: true),
            ],
            rows: [
              [
                'Solar Rooftop PV',
                '${engine.solarRows.length} arrays installed',
                '0.792 kg/kWh avoided',
                '-${engine.totalSolarOffsetTons.toStringAsFixed(3)}',
              ],
              [
                'Native Tree Canopy',
                '${engine.treeRows.fold(0, (sum, t) => sum + t.treeCount)} mature trees',
                '15.0 - 62.5 kg/tree/yr',
                '-${engine.totalTreeOffsetTons.toStringAsFixed(3)}',
              ],
              [
                'Waste Recycling & Compost',
                '${engine.wasteRows.length} material streams',
                '0.20 - 8.50 kg/kg',
                '-${engine.totalWasteOffsetTons.toStringAsFixed(3)}',
              ],
            ],
            totalRow: [
              'Total Clean Offsets',
              '-',
              '-',
              '-${engine.totalCleanOffsetsTons.toStringAsFixed(3)}',
            ],
            totalIsGreen: true,
          ),
          if (engine.vehicles.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildSectionHeading('Campus Vehicles Activity Breakdown', _secondary),
            pw.SizedBox(height: 6),
            _buildStyledTable(
              columns: const [
                _PdfCol('Vehicle Type', flex: 1.5),
                _PdfCol('Fuel', flex: 1.2),
                _PdfCol('Ownership', flex: 1.8),
                _PdfCol('Count', flex: 0.9, alignRight: true),
                _PdfCol('Annual (tCO2e)', flex: 1.2, alignRight: true),
              ],
              rows: [
                for (final v in engine.vehicles)
                  [
                    v.type.toUpperCase(),
                    v.fuel.toUpperCase(),
                    v.ownership,
                    '${v.count.toInt()}',
                    v.annualTons.toStringAsFixed(3),
                  ],
              ],
            ),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildLogoBadge({
    required pw.ImageProvider? logoImage,
    required String initials,
    required double size,
  }) {
    if (logoImage != null) {
      return pw.Container(
        width: size,
        height: size,
        padding: const pw.EdgeInsets.all(3),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(8),
          border: pw.Border.all(color: _borderColor, width: 0.8),
        ),
        child: pw.Image(logoImage, fit: pw.BoxFit.contain),
      );
    }
    return pw.Container(
      width: size,
      height: size,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        color: _primaryDark,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Text(
        initials,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: size * 0.36,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  static pw.Table _buildStyledTable({
    required List<_PdfCol> columns,
    required List<List<String>> rows,
    List<String>? totalRow,
    bool totalIsGreen = false,
  }) {
    final columnWidths = <int, pw.TableColumnWidth>{
      for (var i = 0; i < columns.length; i++)
        i: pw.FlexColumnWidth(columns[i].flex),
    };

    return pw.Table(
      columnWidths: columnWidths,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      border: pw.TableBorder.symmetric(
        inside: pw.BorderSide(color: _borderColor, width: 0.45),
        outside: pw.BorderSide(color: _borderColor, width: 0.7),
      ),
      children: [
        pw.TableRow(
          repeat: true,
          decoration: pw.BoxDecoration(color: _dark),
          children: [
            for (final col in columns)
              _buildTableCell(
                col.label,
                isHeader: true,
                alignRight: col.alignRight,
              ),
          ],
        ),
        for (var r = 0; r < rows.length; r++)
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: r.isOdd ? _stripeBg : PdfColors.white,
            ),
            children: [
              for (var c = 0; c < columns.length; c++)
                _buildTableCell(
                  c < rows[r].length ? rows[r][c] : '',
                  alignRight: columns[c].alignRight,
                ),
            ],
          ),
        if (totalRow != null)
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: totalIsGreen ? _lightGreen : _totalBg,
            ),
            children: [
              for (var c = 0; c < columns.length; c++)
                _buildTableCell(
                  c < totalRow.length ? totalRow[c] : '',
                  isTotal: true,
                  isGreenTotal: totalIsGreen,
                  alignRight: columns[c].alignRight,
                ),
            ],
          ),
      ],
    );
  }

  static pw.Widget _buildMetaCell(String label, String value) {
    return pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 7.5, color: _textMuted),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: _dark,
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSectionHeading(String title, PdfColor color) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(width: 3.5, height: 13, color: color),
        pw.SizedBox(width: 6),
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 10.5,
            fontWeight: pw.FontWeight.bold,
            color: _dark,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildPdfHeroStat(
    String title,
    String value,
    PdfColor color, {
    bool isHighlight = false,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 7.5,
            fontWeight: pw.FontWeight.bold,
            color: _textMuted,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: isHighlight ? 14 : 12.5,
            fontWeight: pw.FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildPdfMetricTile(String label, String value, String sub) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(9),
      decoration: pw.BoxDecoration(
        color: _stripeBg,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borderColor, width: 0.6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 7.5, color: _textMuted)),
          pw.SizedBox(height: 3),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: _dark,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(sub, style: pw.TextStyle(fontSize: 7, color: _textMuted)),
        ],
      ),
    );
  }

  static pw.Widget _buildTableCell(
    String text, {
    bool isHeader = false,
    bool isTotal = false,
    bool isGreenTotal = false,
    bool alignRight = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: (isHeader || isTotal)
              ? pw.FontWeight.bold
              : pw.FontWeight.normal,
          color: isHeader
              ? PdfColors.white
              : (isTotal && isGreenTotal)
                  ? _primaryDark
                  : isTotal
                      ? _dark
                      : _navyMuted,
        ),
      ),
    );
  }
}

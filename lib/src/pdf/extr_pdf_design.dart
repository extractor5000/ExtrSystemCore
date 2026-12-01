import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum ExtrPdfProfile {
  standard,
  detailed,
  compact,
  printOptimized,
  attachmentFocused,
  diagnostic,
}

enum ExtrPdfTemplate {
  generic,
  shellStatus,
  subVaults,
  qretcScan,
  nodepadNotes,
  calendarAgenda,
  calcReport,
  infoNetReport,
  copyScratchArchive,
  feedbackReport,
}

final class ExtrPdfTemplateSpec {
  const ExtrPdfTemplateSpec({
    required this.id,
    required this.label,
    required this.accent,
    required this.softFill,
  });

  final String id;
  final String label;
  final PdfColor accent;
  final PdfColor softFill;

  static ExtrPdfTemplateSpec forTemplate(ExtrPdfTemplate template) {
    const specs = <ExtrPdfTemplate, ExtrPdfTemplateSpec>{
      ExtrPdfTemplate.generic: ExtrPdfTemplateSpec(
        id: 'generic',
        label: 'ExtrSystem PDF',
        accent: PdfColor.fromInt(0xFF5B4BDB),
        softFill: PdfColor.fromInt(0xFFF8FAFC),
      ),
      ExtrPdfTemplate.shellStatus: ExtrPdfTemplateSpec(
        id: 'shell-status',
        label: 'Shell állapot',
        accent: PdfColor.fromInt(0xFF5B4BDB),
        softFill: PdfColor.fromInt(0xFFF5F3FF),
      ),
      ExtrPdfTemplate.subVaults: ExtrPdfTemplateSpec(
        id: 'sub-vaults',
        label: 'Előfizetések',
        accent: PdfColor.fromInt(0xFF0F766E),
        softFill: PdfColor.fromInt(0xFFF0FDFA),
      ),
      ExtrPdfTemplate.qretcScan: ExtrPdfTemplateSpec(
        id: 'qretc-scan',
        label: 'QR / vonalkód',
        accent: PdfColor.fromInt(0xFF0369A1),
        softFill: PdfColor.fromInt(0xFFF0F9FF),
      ),
      ExtrPdfTemplate.nodepadNotes: ExtrPdfTemplateSpec(
        id: 'nodepad-notes',
        label: 'Jegyzetek',
        accent: PdfColor.fromInt(0xFFB45309),
        softFill: PdfColor.fromInt(0xFFFFFBEB),
      ),
      ExtrPdfTemplate.calendarAgenda: ExtrPdfTemplateSpec(
        id: 'calendar-agenda',
        label: 'Naptár',
        accent: PdfColor.fromInt(0xFFBE123C),
        softFill: PdfColor.fromInt(0xFFFFF1F2),
      ),
      ExtrPdfTemplate.calcReport: ExtrPdfTemplateSpec(
        id: 'calc-report',
        label: 'Számítás',
        accent: PdfColor.fromInt(0xFF15803D),
        softFill: PdfColor.fromInt(0xFFF0FDF4),
      ),
      ExtrPdfTemplate.infoNetReport: ExtrPdfTemplateSpec(
        id: 'infonet-report',
        label: 'InfoNet',
        accent: PdfColor.fromInt(0xFF4338CA),
        softFill: PdfColor.fromInt(0xFFEEF2FF),
      ),
      ExtrPdfTemplate.copyScratchArchive: ExtrPdfTemplateSpec(
        id: 'copy-scratch-archive',
        label: 'Vágólap-archívum',
        accent: PdfColor.fromInt(0xFF7E22CE),
        softFill: PdfColor.fromInt(0xFFFAF5FF),
      ),
      ExtrPdfTemplate.feedbackReport: ExtrPdfTemplateSpec(
        id: 'feedback-report',
        label: 'Visszajelzés',
        accent: PdfColor.fromInt(0xFF9F1239),
        softFill: PdfColor.fromInt(0xFFFFF1F2),
      ),
    };
    return specs[template]!;
  }
}

/// Central PDF tokens. Modules provide content and select a relevant profile.
final class ExtrPdfDesign {
  const ExtrPdfDesign({
    this.profile = ExtrPdfProfile.standard,
    this.template = ExtrPdfTemplate.generic,
  });

  final ExtrPdfProfile profile;
  final ExtrPdfTemplate template;

  ExtrPdfTemplateSpec get templateSpec =>
      ExtrPdfTemplateSpec.forTemplate(template);

  PdfColor get accent => PdfColor.fromInt(
    profile == ExtrPdfProfile.printOptimized
        ? 0xFF334155
        : templateSpec.accent.toInt(),
  );
  PdfColor get ink => PdfColor.fromInt(0xFF1F2937);
  PdfColor get muted => PdfColor.fromInt(0xFF64748B);
  PdfColor get line => PdfColor.fromInt(0xFFE2E8F0);
  PdfColor get softFill => templateSpec.softFill;
  double get pageMargin => profile == ExtrPdfProfile.compact ? 28 : 40;
  double get bodySize => profile == ExtrPdfProfile.compact ? 8.5 : 9.5;

  pw.TextStyle get title =>
      pw.TextStyle(fontSize: 19, fontWeight: pw.FontWeight.bold, color: ink);
  pw.TextStyle get section =>
      pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: accent);
  pw.TextStyle get body => pw.TextStyle(fontSize: bodySize, color: ink);
  pw.TextStyle get caption => pw.TextStyle(fontSize: 8, color: muted);
}

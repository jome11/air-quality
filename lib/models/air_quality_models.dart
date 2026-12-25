import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum AirQualityStatus { good, moderate, poor }

AirQualityStatus parseStatus(String? statusStr) {
  switch (statusStr?.toLowerCase()) {
    case 'good':
      return AirQualityStatus.good;
    case 'moderate':
      return AirQualityStatus.moderate;
    case 'poor':
      return AirQualityStatus.poor;
    default:
      return AirQualityStatus.good;
  }
}

String airQualityStatusToString(AirQualityStatus status) {
  switch (status) {
    case AirQualityStatus.good:
      return 'good';
    case AirQualityStatus.moderate:
      return 'moderate';
    case AirQualityStatus.poor:
      return 'poor';
  }
}

// Format UTC DateTime to Africa/Addis_Ababa (UTC+3)
String formatAddisAbabaTime(DateTime utcTime, {String pattern = 'yyyy-MM-dd HH:mm:ss'}) {
  final localTime = utcTime.toUtc().add(const Duration(hours: 3));
  return DateFormat(pattern).format(localTime);
}

class LocationModel {
  final String id;
  final String name;
  final String type;
  final String description;
  final String notes;
  final double lat;
  final double lng;
  final String? deviceId;
  final bool online;
  final DateTime? lastSeen;

  LocationModel({
    required this.id,
    required this.name,
    this.type = 'Residential',
    this.description = '',
    this.notes = '',
    required this.lat,
    required this.lng,
    this.deviceId,
    required this.online,
    this.lastSeen,
  });

  LocationModel copyWith({
    String? id,
    String? name,
    String? type,
    String? description,
    String? notes,
    double? lat,
    double? lng,
    String? deviceId,
    bool? online,
    DateTime? lastSeen,
  }) {
    return LocationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      deviceId: deviceId ?? this.deviceId,
      online: online ?? this.online,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      id: json['id'] as String? ?? 'loc-${DateTime.now().millisecondsSinceEpoch}',
      name: json['name'] as String? ?? 'Unknown Location',
      type: json['type'] as String? ?? 'Residential',
      description: json['description'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 9.0,
      lng: (json['lng'] as num?)?.toDouble() ?? 38.7,
      deviceId: json['device_id'] as String?,
      online: json['online'] as bool? ?? true,
      lastSeen: json['last_seen'] != null
          ? DateTime.parse(json['last_seen'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'description': description,
        'notes': notes,
        'lat': lat,
        'lng': lng,
        'device_id': deviceId,
        'online': online,
        'last_seen': lastSeen?.toIso8601String(),
      };
}

class ReadingModel {
  final String locationId;
  final DateTime timestamp;
  final double? temperatureC;
  final double? humidityPct;
  final int? gasRaw;
  final double? dustPcs;
  final AirQualityStatus status;

  ReadingModel({
    required this.locationId,
    required this.timestamp,
    this.temperatureC,
    this.humidityPct,
    this.gasRaw,
    this.dustPcs,
    required this.status,
  });

  factory ReadingModel.fromJson(Map<String, dynamic> json) {
    return ReadingModel(
      locationId: json['location_id'] as String? ?? json['device_id'] as String? ?? 'unknown',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
      temperatureC: (json['temperature_c'] as num?)?.toDouble(),
      humidityPct: (json['humidity_pct'] as num?)?.toDouble(),
      gasRaw: (json['gas_raw'] as num?)?.toInt(),
      dustPcs: (json['dust_pcs'] as num?)?.toDouble(),
      status: parseStatus(json['status'] as String?),
    );
  }

  Map<String, dynamic> toJson() => {
        'location_id': locationId,
        'timestamp': timestamp.toIso8601String(),
        'temperature_c': temperatureC,
        'humidity_pct': humidityPct,
        'gas_raw': gasRaw,
        'dust_pcs': dustPcs,
        'status': airQualityStatusToString(status),
      };
}

enum AlertKind { alert, normal, fault }

AlertKind parseAlertKind(String? kindStr) {
  switch (kindStr?.toLowerCase()) {
    case 'a':
      return AlertKind.alert;
    case 'o':
      return AlertKind.normal;
    case 'f':
      return AlertKind.fault;
    default:
      return AlertKind.alert;
  }
}

class AlertModel {
  final DateTime ts;
  final AlertKind kind;
  final String text;

  AlertModel({
    required this.ts,
    required this.kind,
    required this.text,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      ts: json['ts'] != null ? DateTime.parse(json['ts'] as String) : DateTime.now(),
      kind: parseAlertKind(json['kind'] as String?),
      text: json['text'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'ts': ts.toIso8601String(),
        'kind': kind == AlertKind.alert ? 'a' : (kind == AlertKind.normal ? 'o' : 'f'),
        'text': text,
      };
}

class SeriesPointModel {
  final DateTime t;
  final double? temperatureC;
  final double? humidityPct;
  final int? gasRaw;
  final double? dustPcs;

  SeriesPointModel({
    required this.t,
    this.temperatureC,
    this.humidityPct,
    this.gasRaw,
    this.dustPcs,
  });

  factory SeriesPointModel.fromJson(Map<String, dynamic> json) {
    return SeriesPointModel(
      t: json['t'] != null ? DateTime.parse(json['t'] as String) : DateTime.now(),
      temperatureC: (json['temperature_c'] as num?)?.toDouble(),
      humidityPct: (json['humidity_pct'] as num?)?.toDouble(),
      gasRaw: (json['gas_raw'] as num?)?.toInt(),
      dustPcs: (json['dust_pcs'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        't': t.toIso8601String(),
        'temperature_c': temperatureC,
        'humidity_pct': humidityPct,
        'gas_raw': gasRaw,
        'dust_pcs': dustPcs,
      };
}

class MetricSummaryModel {
  final double? min;
  final double? avg;
  final double? max;

  MetricSummaryModel({this.min, this.avg, this.max});

  factory MetricSummaryModel.fromJson(Map<String, dynamic> json) {
    return MetricSummaryModel(
      min: (json['min'] as num?)?.toDouble(),
      avg: (json['avg'] as num?)?.toDouble(),
      max: (json['max'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {'min': min, 'avg': avg, 'max': max};
}

class SummaryModel {
  final MetricSummaryModel? temperatureC;
  final MetricSummaryModel? humidityPct;
  final MetricSummaryModel? gasRaw;
  final MetricSummaryModel? dustPcs;
  final double poorSharePct;
  final int sampleCount;

  SummaryModel({
    this.temperatureC,
    this.humidityPct,
    this.gasRaw,
    this.dustPcs,
    required this.poorSharePct,
    required this.sampleCount,
  });

  factory SummaryModel.fromJson(Map<String, dynamic> json) {
    return SummaryModel(
      temperatureC: json['temperature_c'] != null ? MetricSummaryModel.fromJson(json['temperature_c']) : null,
      humidityPct: json['humidity_pct'] != null ? MetricSummaryModel.fromJson(json['humidity_pct']) : null,
      gasRaw: json['gas_raw'] != null ? MetricSummaryModel.fromJson(json['gas_raw']) : null,
      dustPcs: json['dust_pcs'] != null ? MetricSummaryModel.fromJson(json['dust_pcs']) : null,
      poorSharePct: (json['poor_share_pct'] as num?)?.toDouble() ?? 0.0,
      sampleCount: (json['sample_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'temperature_c': temperatureC?.toJson(),
        'humidity_pct': humidityPct?.toJson(),
        'gas_raw': gasRaw?.toJson(),
        'dust_pcs': dustPcs?.toJson(),
        'poor_share_pct': poorSharePct,
        'sample_count': sampleCount,
      };
}

class LocationSeriesModel {
  final String locationId;
  final List<SeriesPointModel> series;
  final SummaryModel summary;

  LocationSeriesModel({
    required this.locationId,
    required this.series,
    required this.summary,
  });

  factory LocationSeriesModel.fromJson(Map<String, dynamic> json) {
    var rawSeries = json['series'] as List? ?? [];
    List<SeriesPointModel> seriesList =
        rawSeries.map((e) => SeriesPointModel.fromJson(e)).toList();

    return LocationSeriesModel(
      locationId: json['location_id'] as String? ?? 'unknown',
      series: seriesList,
      summary: SummaryModel.fromJson(json['summary'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() => {
        'location_id': locationId,
        'series': series.map((e) => e.toJson()).toList(),
        'summary': summary.toJson(),
      };
}

class CompareResponseModel {
  final DateTime from;
  final DateTime to;
  final List<LocationSeriesModel> locations;

  CompareResponseModel({
    required this.from,
    required this.to,
    required this.locations,
  });

  factory CompareResponseModel.fromJson(Map<String, dynamic> json) {
    var rawLocs = json['locations'] as List? ?? [];
    List<LocationSeriesModel> locsList =
        rawLocs.map((e) => LocationSeriesModel.fromJson(e)).toList();

    return CompareResponseModel(
      from: json['from'] != null ? DateTime.parse(json['from'] as String) : DateTime.now().subtract(const Duration(days: 1)),
      to: json['to'] != null ? DateTime.parse(json['to'] as String) : DateTime.now(),
      locations: locsList,
    );
  }

  Map<String, dynamic> toJson() => {
        'from': from.toUtc().toIso8601String(),
        'to': to.toUtc().toIso8601String(),
        'locations': locations.map((e) => e.toJson()).toList(),
      };
}

class FactorModel {
  final String locationId;
  final String text;

  FactorModel({required this.locationId, required this.text});

  factory FactorModel.fromJson(Map<String, dynamic> json) {
    return FactorModel(
      locationId: json['location_id'] as String? ?? '',
      text: json['text'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'location_id': locationId, 'text': text};
}

class ReportMetricModel {
  final String metric;
  final String text;

  ReportMetricModel({required this.metric, required this.text});

  factory ReportMetricModel.fromJson(Map<String, dynamic> json) {
    return ReportMetricModel(
      metric: json['metric'] as String? ?? '',
      text: json['text'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'metric': metric, 'text': text};
}

class ReportModel {
  final String overview;
  final List<ReportMetricModel> metrics;
  final List<FactorModel> explanations;
  final String limitations;
  final String conclusion;

  ReportModel({
    required this.overview,
    required this.metrics,
    required this.explanations,
    required this.limitations,
    required this.conclusion,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    var rawMetrics = json['metrics'] as List? ?? [];
    var rawExplanations = json['explanations'] as List? ?? [];
    return ReportModel(
      overview: json['overview'] as String? ?? '',
      metrics: rawMetrics.map((e) => ReportMetricModel.fromJson(e)).toList(),
      explanations: rawExplanations.map((e) => FactorModel.fromJson(e)).toList(),
      limitations: json['limitations'] as String? ?? '',
      conclusion: json['conclusion'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'overview': overview,
        'metrics': metrics.map((e) => e.toJson()).toList(),
        'explanations': explanations.map((e) => e.toJson()).toList(),
        'limitations': limitations,
        'conclusion': conclusion,
      };
}

class AnalysisModel {
  final ReportModel? report;
  final String summary;
  final List<String> keyPoints;
  final List<FactorModel> likelyFactors;
  final Map<String, dynamic> dataUsed;
  final DateTime generatedAt;
  final String disclaimer;

  AnalysisModel({
    this.report,
    required this.summary,
    required this.keyPoints,
    required this.likelyFactors,
    required this.dataUsed,
    required this.generatedAt,
    required this.disclaimer,
  });

  factory AnalysisModel.fromJson(Map<String, dynamic> json) {
    var rawFactors = json['likely_factors'] as List? ?? [];
    var rawPoints = json['key_points'] as List? ?? [];
    ReportModel? rep;
    if (json['report'] != null) {
      rep = ReportModel.fromJson(json['report']);
    }
    return AnalysisModel(
      report: rep,
      summary: json['summary'] as String? ?? '',
      keyPoints: rawPoints.map((e) => e.toString()).toList(),
      likelyFactors: rawFactors.map((e) => FactorModel.fromJson(e)).toList(),
      dataUsed: json['data_used'] as Map<String, dynamic>? ?? {},
      generatedAt: json['generated_at'] != null ? DateTime.parse(json['generated_at'] as String) : DateTime.now(),
      disclaimer: json['disclaimer'] as String? ?? 'AI-generated interpretation of the measured data and the location notes. Contributing factors are possible explanations, not confirmed causes. Sensor values are relative and uncalibrated.',
    );
  }

  Map<String, dynamic> toJson() => {
        if (report != null) 'report': report!.toJson(),
        'summary': summary,
        'key_points': keyPoints,
        'likely_factors': likelyFactors.map((e) => e.toJson()).toList(),
        'data_used': dataUsed,
        'generated_at': generatedAt.toIso8601String(),
        'disclaimer': disclaimer,
      };
}

class GeocodeModel {
  final String displayName;
  final double lat;
  final double lng;

  GeocodeModel({required this.displayName, required this.lat, required this.lng});

  factory GeocodeModel.fromJson(Map<String, dynamic> json) {
    return GeocodeModel(
      displayName: json['display_name'] as String? ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'display_name': displayName,
        'lat': lat,
        'lng': lng,
      };
}

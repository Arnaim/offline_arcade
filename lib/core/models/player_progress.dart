import 'package:flutter/material.dart';

String arcadeDay(DateTime date) =>
    '${date.year.toString().padLeft(4,'0')}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';

DateTime calendarOffset(DateTime day, int offset) =>
    DateTime(day.year,day.month,day.day+offset);

class SessionRecord {
  const SessionRecord({required this.gameId, required this.date, required this.mode,
    this.score, this.won, this.newBest = false});
  final String gameId, date, mode;
  final int? score;
  final bool? won;
  final bool newBest;

  Map<String,dynamic> toJson() => {
    'game':gameId,'date':date,'mode':mode,'score':score,'won':won,'best':newBest,
  };
  factory SessionRecord.fromJson(Map<String,dynamic> json) => SessionRecord(
    gameId:json['game'] as String,date:json['date'] as String,
    mode:json['mode'] as String,score:json['score'] as int?,
    won:json['won'] as bool?,newBest:json['best'] == true,
  );
}

enum CabinetSkin {
  classic('Classic cabinet',0,Color(0xFFFBBF24)),
  cyan('Cyber cyan',60,Color(0xFF22B8D5)),
  mint('Jungle mint',90,Color(0xFF35B981)),
  rose('Neon rose',120,Color(0xFFE56DB3)),
  violet('Purple dusk',150,Color(0xFF9870E7));

  const CabinetSkin(this.title,this.cost,this.color);
  final String title;
  final int cost;
  final Color color;
}

/// Mastery reflects completed play sessions, not a scientific skill measure.
String masteryFor(int sessions) {
  if (sessions >= 30) return 'Platinum';
  if (sessions >= 15) return 'Gold';
  if (sessions >= 5) return 'Silver';
  if (sessions > 0) return 'Bronze';
  return 'Unranked';
}

import 'package:flutter/material.dart';

enum ChallengeType {
  quiz,
  codePuzzle,
  bugHunter,
  predictOutput,
  algorithmChallenge,
  miniMission
}

class MissionModel {
  final String id;
  final String title;
  final String description;
  final String learningSummary;
  final ChallengeType type;
  final int xpReward;
  final Offset mapPosition; // Koordinat (X, Y) di World Map
  final String requiredMissionId; // Pre-requisite mission

  const MissionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.learningSummary,
    required this.type,
    required this.xpReward,
    required this.mapPosition,
    this.requiredMissionId = '',
  });
}
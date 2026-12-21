// ignore_for_file: deprecated_member_use

import 'dart:math';
import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/game/mario_translation/question_display.dart';
import 'package:life_pilot/game/translation/service_offline_translation_speech.dart';
import 'package:life_pilot/game/mario_translation/word_item.dart';

import 'player.dart';
import 'enemy.dart';
import 'package:life_pilot/game/mario_translation/controller_game_mario_translation.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/utils/const.dart';

class PageGameMarioTranslation extends FlameGame
    with HasCollisionDetection, HasKeyboardHandlerComponents, TapCallbacks {
  List<WordItem> optionItems = [];
  late double sizeX;
  late double sizeY;
  late Player player;
  late RectangleComponent ground;
  late ControllerGameMarioTranslation controller;
  final _controllerReady = Completer<ControllerGameMarioTranslation>();
  Future<ControllerGameMarioTranslation> get controllerReady =>
      _controllerReady.future;
  final String gameId;
  final int gameLevel;
  final String questionBank;
  final ServiceGame? service;
  final bool audioEnabled;
  final bool deviceSpeechOnly;
  final ServiceOfflineTranslationSpeech? offlineSpeech;
  final VoidCallback? onClosed;
  final String userName;
  final String scoreLabel;
  final String questionLabel;
  final VoidCallback onFinished;
  late QuestionDisplay questionTitle;
  late QuestionDisplay questionText;
  late QuestionDisplay scoreText;
  bool _hasFinished = false;
  bool _controllerStarted = false;

  // 世界大小
  double screenW = 800;
  double screenH = 500;

  PageGameMarioTranslation({
    required this.gameId,
    required this.gameLevel,
    required this.userName,
    required this.scoreLabel,
    required this.questionLabel,
    required this.onFinished,
    this.questionBank = 'admin',
    this.service,
    this.audioEnabled = true,
    this.deviceSpeechOnly = false,
    this.offlineSpeech,
    this.onClosed,
  });

  @override
  Color backgroundColor() => GameColors.sky; // 天空藍

  void layoutByScreen() {
    if (!isLoaded) return; // ⭐ 防止還沒 onLoad 就執行

    final groundY = screenH - sizeY;

    // ⭐ 地板
    ground.position = Vector2(0, groundY);
    ground.size = Vector2(screenW, sizeX);

    // ⭐ Player
    player.position.y = groundY - sizeX;

    // ⭐ Enemy（如果存在）
    for (final e in children.whereType<Enemy>()) {
      e.position.y = player.position.y;
      e.position.x = screenW * 2 / 3;
    }

    int i = 0;
    for (final e in children.whereType<WordItem>()) {
      e.position.y = player.position.y - (i + 1) * 120;
      e.position.x = screenW / 2;
      i = i + 1;
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final viewportSize = camera.viewport.size;
    screenW = max(viewportSize.x, 320);
    screenH = max(viewportSize.y, 320);
    sizeX = 50;
    sizeY = 200;
    controller = ControllerGameMarioTranslation(
      gameId: gameId,
      gameLevel: gameLevel == -1 ? 1 : gameLevel,
      questionBank: questionBank,
      userName: userName,
      service: service ?? ServiceGame(),
      audioEnabled: audioEnabled,
      deviceSpeechOnly: deviceSpeechOnly,
      offlineSpeech: offlineSpeech,
      maxQuestions: gameLevel == -1 ? 10 : 999,
    );
    _controllerStarted = true;
    _controllerReady.complete(controller);
    await controller.loadNextQuestion();

    // 地板
    ground = RectangleComponent(
      position: Vector2(0, screenH - sizeY),
      size: Vector2(screenW, sizeX),
      paint: Paint()..color = GameColors.ground,
    );

    add(ground);

    // 玩家
    player = Player(
      position: Vector2(sizeX + 50, ground.position.y - sizeX),
      size: Vector2(sizeX, sizeX),
    );
    add(player);

    /**
     * add(
      RectangleComponent(
        size: Vector2(max(screenW, screenH), 90),
        paint: Paint()..color = GameColors.hud,
      ),
    ); 
    */

    addHud();
    layoutByScreen(); // ⭐ 初始化位置
  }

  /// Keep score/question placement consistent across game loading and tests.
  void addHud() {
    // 分數 HUD
    scoreText = QuestionDisplay(
      text: '$scoreLabel: ${controller.score}',
      controller: controller,
      positionX: 96,
      positionY: 50,
      sizeX: max(80, screenW - 112),
      sizeY: sizeX,
      isEmphasized: true,
    )..priority = 100;

    // ⭐ 設定為 HUD（固定在畫面上）
    add(scoreText);

    final questionLabelWidth = (questionLabel.runes.length * 22 + 32)
        .clamp(100, 220)
        .toDouble();
    // Reserve the left control area; stack question text on narrow screens.
    final stackQuestion = screenW < 600;
    final questionTextX = stackQuestion ? 96.0 : 96 + questionLabelWidth;
    final questionY = max(100.0, scoreText.y + scoreText.height + 8);

    // 題目 HUD
    questionTitle = QuestionDisplay(
      text: '$questionLabel: ',
      controller: controller,
      positionX: 96,
      positionY: questionY,
      sizeX: min(questionLabelWidth, max(80, screenW - 112)),
      sizeY: sizeX,
    )..priority = 90;

    // ⭐ 設定為 HUD（固定在畫面上）
    add(questionTitle);

    // 題目 HUD
    questionText = QuestionDisplay(
      text: controller.currentQuestion?.question ?? '',
      controller: controller,
      positionX: questionTextX,
      positionY: stackQuestion
          ? questionTitle.y + questionTitle.height + 8
          : questionY,
      sizeX: max(80, screenW - questionTextX - 16),
      sizeY: sizeX,
    )..priority = 100;

    // ⭐ 設定為 HUD（固定在畫面上）
    add(questionText);
  }

  @override
  void onMount() {
    super.onMount();
    spawnEnemy();
  }

  void spawnEnemy() {
    if (children.whereType<Enemy>().isNotEmpty) return;
    player.position.x = sizeX;
    add(
      Enemy(
        position: Vector2(screenW * 2 / 3, player.position.y),
        size: Vector2(sizeX, sizeX),
        onStomp: () {
          spawnOptions();
        },
      ),
    );
  }

  bool isAnswering = false;

  Future<void> shoot() async {
    player.shoot();
  }

  void finishGame() {
    if (_hasFinished) return;
    _hasFinished = true;
    Future.microtask(onFinished);
  }

  void spawnOptions() {
    if (isAnswering) return;
    final q = controller.currentQuestion;
    if (q == null) return;

    isAnswering = true;

    for (int i = 0; i < q.options.length; i++) {
      late final WordItem item;
      item = WordItem(
        controller: controller,
        word: q.options[i],
        onHitByBullet: () async {
          if (optionItems.contains(item)) {
            optionItems.remove(item);
          }
          //optionItems.remove(item); // 刪除列表
          //item.removeFromParent(); // 刪除畫面
          if (optionItems.isEmpty) {
            nextRound();
          }
        },
        position: Vector2(screenW / 2, player.position.y - (i + 1) * 120),
        onCollect: (word) async {
          bool isRightAnswer = await controller.answer(word);

          if (controller.isFinished) {
            for (final option in optionItems) {
              option.removeFromParent();
            }
            optionItems.clear();
            finishGame();
            return;
          }

          if (isRightAnswer) {
            for (var o in optionItems) {
              o.removeFromParent();
            }

            nextRound();
          } else {
            optionItems.removeWhere((o) {
              if (o.word == word) {
                o.removeFromParent();
                return true;
              }
              return false;
            });
            if (optionItems.isEmpty) {
              nextRound();
            }
            questionText.updateText(q.question);
            scoreText.updateText('$scoreLabel: ${controller.score}');
          }
          if (controller.isFinished) {
            finishGame();
          }
        },
      )..priority = 10;
      optionItems.add(item);
      add(item);
    }
  }

  Future<void> nextRound() async {
    isAnswering = false;
    await controller.loadNextQuestion();

    questionText.updateText(controller.currentQuestion?.question ?? '');
    scoreText.updateText('$scoreLabel: ${controller.score}');

    spawnEnemy();
  }

  double enemySpawnTimer = 0;
  @override
  void update(double dt) {
    super.update(dt);
    enemySpawnTimer += dt;

    final noOption = optionItems.isEmpty;
    final noEnemy = children.whereType<Enemy>().isEmpty;

    if (enemySpawnTimer >= 1.5) {
      enemySpawnTimer = 0;
      optionItems.removeWhere((e) => !e.isMounted); // 🧹 強制同步清理
      if (noOption && noEnemy) {
        spawnEnemy();
      }
    }
    /*// 鏡頭跟隨玩家 (Flame 1.35.1 官方做法)
    final viewport = camera.viewport;
    if (viewport is FixedResolutionViewport) {
      final halfWidth = viewport.resolution.x / 2;
      final halfHeight = viewport.resolution.y / 2;

      camera.viewfinder.position = Vector2(
        (player.position.x - halfWidth)
            .clamp(0, screenW - viewport.resolution.x),
        (player.position.y - halfHeight)
            .clamp(0, screenH - viewport.resolution.y),
      );
    }*/
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);

    if (size.x <= 0 || size.y <= 0) return;
    screenW = max(size.x, 320);
    screenH = max(size.y, 320);

    if (isLoaded) {
      layoutByScreen(); // ⭐ 用新的 screenW / screenH
    }
  }

  @override
  void onRemove() {
    onClosed?.call();
    if (_controllerStarted) controller.dispose();
    super.onRemove();
  }
}

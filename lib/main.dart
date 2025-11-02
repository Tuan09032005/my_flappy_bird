import 'dart:ui' show lerpDouble;
import 'dart:math';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/input.dart';
import 'package:flutter/material.dart';
import 'package:flame_audio/flame_audio.dart';


void main() {
  runApp(GameWidget(game: FlappyGame()));
}

class FlappyGame extends FlameGame with TapDetector {
  late SpriteComponent background;
  late SpriteComponent ground;
  late Bird bird;
  final List<PipePair> pipes = [];

  double pipeTimer = 0;
  int score = 0;
  bool isStarted = false;
  bool isGameOver = false;
  late SpriteComponent gameOverText;
  late SpriteComponent messageText;

  Map<int, Sprite> numberSprites = {};
  List<SpriteComponent> scoreDigits = [];

  @override
  Future<void> onLoad() async {
    await images.loadAll([
      'background-day.png',
      'base.png',
      'pipe_body.png',
      'pipe_head.png',
      'yellowbird-upflap.png',
      'yellowbird-midflap.png',
      'yellowbird-downflap.png',
      'gameover.png',
      'message.png',
      '0.png','1.png','2.png','3.png','4.png','5.png','6.png','7.png','8.png','9.png',
    ]);

    await loadNumberSprites();

    background = SpriteComponent()
      ..sprite = await loadSprite('background-day.png')
      ..size = size
      ..priority = 0; // nền dưới cùng

    ground = SpriteComponent()
      ..sprite = await loadSprite('base.png')
      ..size = Vector2(size.x, size.y * 0.15)
      ..position = Vector2(0, size.y * 0.85)
      ..priority = 10; // ✅ mặt đất trên cùng

    bird = Bird()
      ..position = Vector2(size.x / 4, size.y / 1.7)
      ..priority = 5;

    gameOverText = SpriteComponent()
      ..sprite = await loadSprite('gameover.png')
      ..size = Vector2(192, 42)
      ..position = Vector2(size.x / 2 - 96, size.y / 3)
      ..opacity = 0
      ..priority = 20; // chữ game over cao nhất

    messageText = SpriteComponent()
      ..sprite = await loadSprite('message.png')
      ..size = Vector2(300, 550)

      ..opacity = 1
      ..priority = 15;
    messageText.position = size / 2 - messageText.size / 2;


    add(messageText);
    add(background);
    add(bird);
    add(ground);
    add(gameOverText);
  }

  Future<void> loadNumberSprites() async {
    numberSprites = {};
    for (int i = 0; i < 10; i++) {
      numberSprites[i] = await loadSprite('$i.png');
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (!isStarted || isGameOver) return;

    pipeTimer += dt;
    if (pipeTimer > 2.2) {
      pipeTimer = 0;
      addPipe();
    }

    for (final pipe in pipes) {
      pipe.update(dt);
    }

    pipes.removeWhere((p) => p.offScreen);

    for (final pipe in pipes) {
      if (pipe.collides(bird)) {
        FlameAudio.play('hit.wav'); // 🔹 âm thanh va ống
        endGame();
        return;
      }
    }

    if (bird.position.y > ground.position.y - bird.size.y / 2) {
      FlameAudio.play('hit.wav'); // 🔹 âm thanh va đất
      endGame();
    }
    // Kiểm tra va chạm với trần
    if (bird.position.y < 0) {
      FlameAudio.play('hit.wav'); // 🔹 âm thanh va trần
      endGame(); // kết thúc game nếu chim bay lên quá cao
    }


    for (final pipe in pipes) {
      if (!pipe.passed && pipe.x + pipe.width < bird.x) {
        pipe.passed = true;
        score++;
        updateScoreDisplay();
        FlameAudio.play('point.wav'); // 🔹 âm thanh vượt ống
      }
    }
  }

  void startGame() {
    isStarted = true;
    isGameOver = false;
    score = 0;
    pipeTimer = 0;
    pipes.clear();
    messageText.opacity = 0; //massage text hien thi tap to play
    gameOverText.opacity = 0; // ẩn lại
    updateScoreDisplay();
    bird.resumeAnimation();



  }

  void restartGame() {
    for (final p in pipes) {
      remove(p.top);
      remove(p.bottom);
    }
    pipes.clear();

    bird.position = Vector2(size.x / 4, size.y / 1.7);
    bird.velocityY = 0;
    bird.angle=0;

    isGameOver = false;
    isStarted = false;
    score = 0;
    gameOverText.opacity = 0;
    messageText.opacity = 1;

    for (var digit in scoreDigits) {
      remove(digit);
    }
    scoreDigits.clear();

    // 🔹 Cập nhật hiển thị (ẩn hết điểm)
    // updateScoreDisplay();

    gameOverText.opacity = 0;
    messageText.opacity = 1;
    bird.resumeAnimation();

  }

  void endGame() {
    isGameOver = true;
    gameOverText.opacity = 1; // 🔹 Hiện “Game Over”
    bird.stopAnimation(); // 🛑 chim ngừng vẫy cánh
    updateScoreDisplay();

    // for (var digit in scoreDigits) {
    //   remove(digit);
    // }
    // scoreDigits.clear();
    updateScoreDisplay();
    FlameAudio.play('die.wav'); // 🔹 âm thanh game over
  }

  void updateScoreDisplay() {
    // Xóa các số hiện tại
    for (var digit in scoreDigits) {
      remove(digit);
    }
    scoreDigits.clear();

    // Chuyển điểm thành chuỗi để tách từng chữ số
    String scoreStr = score.toString();
    const digitWidth = 24.0; // chỉnh theo kích thước file số của bạn
    const digitHeight = 36.0;

    double totalWidth = scoreStr.length * digitWidth;
    double startX = (size.x - totalWidth) / 2;
    double posY = size.y * 0.1;

    for (int i = 0; i < scoreStr.length; i++) {
      int digit = int.parse(scoreStr[i]);
      var digitComp = SpriteComponent(
        sprite: numberSprites[digit]!, // thêm ! vì map có thể null
        size: Vector2(digitWidth, digitHeight),
        position: Vector2(startX + i * digitWidth, posY),
        priority: 20, // đảm bảo hiển thị trên nền
      );

      scoreDigits.add(digitComp);
      add(digitComp);
    }
  }

  void addPipe() async {
    double gap = size.y * 0.24;
    double mid = size.y * 0.45;
    double offset = Random().nextDouble() * (size.y * 0.25) - size.y * 0.125;

    double topHeight = (mid + offset - gap / 2);
    double bottomY = mid + offset + gap / 2;
    double bottomHeight = size.y - bottomY - (size.y * 0.15); // tránh đất

    final topPipe = PipeDynamic(true)
      ..x = size.x
      ..y = 0;
    await add(topPipe);
    topPipe.build(topHeight);

    final bottomPipe = PipeDynamic(false)
      ..x = size.x
      ..y = bottomY;
    await add(bottomPipe);
    bottomPipe.build(bottomHeight);

    final pair = PipePair(topPipe, bottomPipe);
    pipes.add(pair);
  }


//////

  @override
  void onTap() {
    if (!isStarted) {
      startGame();
    } else if (isGameOver) {
      restartGame();
    } else {
      bird.flap();
      FlameAudio.play('wing.wav'); // 🔹 âm thanh flap
    }
  }
}

class Bird extends SpriteAnimationComponent with HasGameRef<FlappyGame> {
  double gravity = 600;
  double flapVelocity = -250;
  double velocityY = 0;




  Bird() : super(size: Vector2(40, 30));

  @override
  Future<void> onLoad() async {
    final up = await gameRef.loadSprite('yellowbird-upflap.png');
    final mid = await gameRef.loadSprite('yellowbird-midflap.png');
    final down = await gameRef.loadSprite('yellowbird-downflap.png');

    animation = SpriteAnimation.spriteList(
      [up, mid, down, mid],
      stepTime: 0.12,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!gameRef.isStarted || gameRef.isGameOver) return;

    velocityY += gravity * dt;
    y += velocityY * dt;
    angle = lerpDouble(angle, velocityY > 0 ? 0.5 : -0.3, 0.1)!;
  }

  void flap() {
    velocityY = flapVelocity;
  }
  void stopAnimation() {
    if (animationTicker != null) {
      animationTicker!.paused = true; // tạm dừng vỗ cánh
    }
  }

  void resumeAnimation() {
    if (animationTicker != null) {
      animationTicker!.paused = false; // bật lại vỗ cánh
    }
  }

}

class PipeDynamic extends PositionComponent with HasGameRef<FlappyGame> {
  final bool isTop;
  bool passed = false;
  bool offScreen = false;

  final double pipeWidth = 52;
  double height = 0;

  late Sprite headSprite;
  late Sprite bodySprite;

  PipeDynamic(this.isTop);

  @override
  Future<void> onLoad() async {
    headSprite = await gameRef.loadSprite('pipe_head.png');
    bodySprite = await gameRef.loadSprite('pipe_body.png');
  }

  void build(double totalHeight) {
    height = totalHeight;

    // Dọn dẹp nếu có component cũ
    removeAll(children.toList());

    int numBodies = ((totalHeight - 23) / 296).ceil();

    for (int i = 0; i < numBodies; i++) {
      double bodyY = isTop
          ? height - 23 - (i + 1) * 296
          : i * 296 + 23;

      final body = SpriteComponent()
        ..sprite = bodySprite
        ..size = Vector2(pipeWidth, 296)
        ..position = Vector2(0, bodyY);

      add(body);
    }

    final head = SpriteComponent()
      ..sprite = headSprite
      ..size = Vector2(pipeWidth, 23)
      ..position = Vector2(0, isTop ? height - 23 : 0);

    add(head);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if ((gameRef as FlappyGame).isGameOver) return;
    x -= 120 * dt;
    if (x + pipeWidth < 0) offScreen = true;
  }

  bool collides(Bird bird) {
    final birdRect = Rect.fromLTWH(bird.x, bird.y, bird.width, bird.height);
    final pipeRect = Rect.fromLTWH(x, y, pipeWidth, height);
    return birdRect.overlaps(pipeRect);
  }
}



class PipePair {
  final PipeDynamic top;
  final PipeDynamic bottom;
  bool passed = false;

  PipePair(this.top, this.bottom);

  double get x => top.x;
  double get width => top.width;
  bool get offScreen => top.offScreen && bottom.offScreen;

  void update(double dt) {
    top.update(dt);
    bottom.update(dt);
  }

  bool collides(Bird bird) {
    return top.collides(bird) || bottom.collides(bird);
  }

  int score = 0;
List<SpriteComponent> scoreDigits = [];


}





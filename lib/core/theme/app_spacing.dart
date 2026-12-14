/// Spacing, radius and size tokens. Use these instead of raw numbers.
abstract final class AppSpacing {
  // Spacing scale.
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  // Layout.
  static const double screenHorizontal = lg;
  static const double cardGap = md;

  // Radius.
  static const double radiusSm = 12;
  static const double radiusMd = 20;
  static const double radiusPill = 24;

  // Sizes.
  static const double minTouchTarget = 48;
  static const double buttonHeight = 48;
  static const double heroIcon = xxl * 2;
  static const double progressStroke = 2.5;
  static const double progressSize = xl;

  // Avatar sizes.
  static const double avatarSm = 28;
  static const double avatarMd = 40;
  static const double avatarLg = 56;
  static const double avatarSticker = 72;

  // Chat
  static const double chatBar = 3;
  static const double labelTracking = 0.8;
  static const double voiceWave = 28;
  static const double voiceRowMax = 280;
  static const double voiceBar = 3;
  static const double voiceBarGap = 2;
  static const double nearBottom = 120;

  // Tic-tac-toe board: 84px cells, 8px apart.
  static const double gameCell = 84;
  static const double gameGap = sm;

  // Station passport grid: tile height at normal text size (it grows with
  // the text scale) and the stamp circle.
  static const double passportTile = 128;
  static const double passportStamp = 44;

  // Full-body avatar heights.
  static const double avatarBodyEditor = 180;

  // Station line on Home.
  static const double stationTileHeight = 56;
  static const double stationRailWidth = 40;
  static const double stationLineWidth = 4;
  static const double stationDot = 7;
  static const double stationDotSelected = 10;

  // Street map.
  static const double mapHeight = 400;
  static const double mapStationSpacing = 56;
  static const double mapEdge = 48;
  static const double mapDot = 16;
  static const double mapDotSelected = 20;
  static const double mapDotBorder = 3;
  static const double mapBadge = 18;
  static const double mapGlow = 120;
  static const double mapRoadThick = 10;
  static const double mapRoadThin = 3;
  static const double mapRiver = 28;
  static const double mapLine = 6;
  static const double mapLineCasing = 12;
  static const double mapStreetGap = 64;
  static const double avatarBodyFriend = 70;
  static const double avatarBodyMe = 78;
  static const double avatarBodyOther = 64;
  static const double avatarGroupOverlap = 12;

  // Story-style ring around avatars.
  static const double ringWidth = 3;
  static const double ringGap = 2;
}

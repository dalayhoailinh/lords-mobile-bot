// A map tile as the game shows it (normal-size kingdom only)
(int, int) tileXY(int zone, int point) {
  final row = (zone >> 4) * 16 + (point >> 4);
  final column = (zone & 0xF) * 16 + (point & 0xF);
  return (column * 2 + (row & 1), row);
}

String tileText(int zone, int point) {
  final (x, y) = tileXY(zone, point);
  return 'X:$x Y:$y';
}

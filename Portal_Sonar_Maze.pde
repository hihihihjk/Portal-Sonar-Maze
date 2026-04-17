/**
 * PORTAL SONAR MAZE - DIFFICULTY SELECTION
 * - Menu at start: Easy, Medium, Hard
 * - Unified 5s Cooldown
 * - Scaled Maze Density
 */

// Game States
final int MENU = 0;
final int PLAYING = 1;
int state = MENU;

int cols, rows;
int w = 25; // Default, will be changed by menu
ArrayList<Cell> grid = new ArrayList<Cell>();
Player player;
Cell bluePortal, orangePortal, goalCell, lastCell;

int zonesX = 3, zonesY = 2;
float pulseRadius = -1;
float maxPulseRange = 300; 
float pulseSpeed = 10;
int lastPulseEndTime = -100000; 
int cooldownTime = 5000; // Unified 5 seconds     

void setup() {
  size(900, 600);
}

void draw() {
  background(0);
  
  if (state == MENU) {
    drawMenu();
  } else if (state == PLAYING) {
    runGame();
  }
}

// --- MENU LOGIC ---
void drawMenu() {
  textAlign(CENTER, CENTER);
  fill(0, 255, 150);
  textSize(40);
  text("PORTAL SONAR MAZE", width/2, height/2 - 100);
  
  textSize(20);
  fill(255);
  text("SELECT DIFFICULTY", width/2, height/2 - 40);
  
  // Draw Buttons
  drawButton(width/2 - 100, height/2 + 0, 200, 40, "EASY", color(0, 200, 0));
  drawButton(width/2 - 100, height/2 + 60, 200, 40, "MEDIUM", color(200, 200, 0));
  drawButton(width/2 - 100, height/2 + 120, 200, 40, "HARD", color(200, 0, 0));
}

void drawButton(float x, float y, float bw, float bh, String label, color col) {
  stroke(255);
  fill(mouseX > x && mouseX < x + bw && mouseY > y && mouseY < y + bh ? col : 30);
  rect(x, y, bw, bh, 5);
  fill(255);
  text(label, x + bw/2, y + bh/2 - 2);
}

// --- GAME LOGIC ---
void runGame() {
  // Sonar Logic
  if (pulseRadius >= 0) {
    pulseRadius += pulseSpeed;
    for (Cell c : grid) {
      float d = dist(player.pos.x * w + w/2, player.pos.y * w + w/2, c.i * w + w/2, c.j * w + w/2);
      if (abs(d - pulseRadius) < 15 && pulseRadius < maxPulseRange) c.opacity = 255;
    }
    if (pulseRadius > maxPulseRange) { pulseRadius = -1; lastPulseEndTime = millis(); }
  }
  
  for (Cell c : grid) { c.fade(); c.show(); }
  player.show();
  
  Cell current = grid.get(index((int)player.pos.x, (int)player.pos.y));
  if (bluePortal != null && orangePortal != null && current != lastCell) {
    if (current == bluePortal) { player.pos.x = orangePortal.i; player.pos.y = orangePortal.j; current = orangePortal; }
    else if (current == orangePortal) { player.pos.x = bluePortal.i; player.pos.y = bluePortal.j; current = bluePortal; }
  }
  lastCell = current;
  if (current == goalCell) generateLevel();
  drawUI();
}

void mousePressed() {
  if (state == MENU) {
    // Check Easy
    if (mouseX > width/2 - 100 && mouseX < width/2 + 100) {
      if (mouseY > height/2 + 0 && mouseY < height/2 + 40) { w = 50; startGame(); }
      if (mouseY > height/2 + 60 && mouseY < height/2 + 100) { w = 25; startGame(); }
      if (mouseY > height/2 + 120 && mouseY < height/2 + 160) { w = 15; startGame(); }
    }
  } else {
    int idx = index(mouseX / w, mouseY / w);
    if (idx >= 0 && idx < grid.size()) {
      Cell target = grid.get(idx);
      if (target.isAnchor) {
        if (mouseButton == LEFT) { if (bluePortal != null) bluePortal.portalType = 0; bluePortal = target; bluePortal.portalType = 1; }
        else if (mouseButton == RIGHT) { if (orangePortal != null) orangePortal.portalType = 0; orangePortal = target; orangePortal.portalType = 2; }
      }
    }
  }
}

void startGame() {
  state = PLAYING;
  generateLevel();
}

void generateLevel() {
  grid.clear();
  bluePortal = null; orangePortal = null; lastCell = null;
  lastPulseEndTime = -100000; 
  cols = width / w; rows = height / w;
  int zW = cols / zonesX; int zH = rows / zonesY;
  for (int j = 0; j < rows; j++) {
    for (int i = 0; i < cols; i++) {
      grid.add(new Cell(i, j, min((i / zW) + (j / zH) * zonesX, 5)));
    }
  }
  for (int z = 0; z < 6; z++) {
    generateZone(z);
    pickAnchorsForZone(z, 3);
  }
  Cell startPos = getRandomCellInZone(0);
  player = new Player(startPos.i, startPos.j);
  goalCell = getRandomCellInZone(5);
}

void drawUI() {
  int timeSinceScan = millis() - lastPulseEndTime;
  float progress = constrain(map(timeSinceScan, 0, cooldownTime, 0, 1), 0, 1);
  textAlign(LEFT, TOP);
  fill(0, 180); rect(10, 10, 220, 60, 5); 
  noStroke(); textSize(12);
  if (progress < 1.0) { fill(255, 50, 50); text("SONAR: RECHARGING (" + ceil((cooldownTime - timeSinceScan) / 1000.0) + "s)", 20, 35); }
  else { fill(0, 255, 150); text("SONAR: READY [SPACE]", 20, 35); }
  fill(40); rect(20, 45, 200, 8); 
  fill(progress < 1.0 ? color(255, 100, 100) : color(0, 255, 150));
  rect(20, 45, 200 * progress, 8); 
}

void keyPressed() {
  if (state == PLAYING) {
    if (key == ' ' && pulseRadius == -1 && (millis() - lastPulseEndTime >= cooldownTime)) pulseRadius = 0;
    Cell c = grid.get(index((int)player.pos.x, (int)player.pos.y));
    if (keyCode == UP && !c.walls[0]) player.pos.y--;
    if (keyCode == RIGHT && !c.walls[1]) player.pos.x++;
    if (keyCode == DOWN && !c.walls[2]) player.pos.y++;
    if (keyCode == LEFT && !c.walls[3]) player.pos.x--;
  }
}

// --- Generator Utilities ---
void pickAnchorsForZone(int zID, int count) {
  int zW = cols / zonesX, zH = rows / zonesY;
  ArrayList<Cell> opts = new ArrayList<Cell>();
  for (Cell c : grid) if (c.zoneID == zID) if (c.i % zW == 0 || c.i % zW == zW-1 || c.j % zH == 0 || c.j % zH == zH-1) opts.add(c);
  for (int i = 0; i < count && opts.size() > 0; i++) { int r = floor(random(opts.size())); opts.get(r).isAnchor = true; opts.remove(r); }
}

void generateZone(int zID) {
  ArrayList<Cell> stack = new ArrayList<Cell>();
  Cell curr = getRandomCellInZone(zID); curr.visited = true;
  while (true) {
    Cell next = curr.checkNeighbors();
    if (next != null) { next.visited = true; stack.add(curr); removeWalls(curr, next); curr = next; }
    else if (stack.size() > 0) curr = stack.remove(stack.size() - 1);
    else break;
  }
}

Cell getRandomCellInZone(int zID) {
  ArrayList<Cell> inZone = new ArrayList<Cell>();
  for (Cell c : grid) if (c.zoneID == zID) inZone.add(c);
  return inZone.get(floor(random(inZone.size())));
}

int index(int i, int j) { if (i < 0 || i >= cols || j < 0 || j >= rows) return 0; return i + j * cols; }

void removeWalls(Cell a, Cell b) {
  int x = a.i - b.i; if (x == 1) { a.walls[3] = false; b.walls[1] = false; } else if (x == -1) { a.walls[1] = false; b.walls[3] = false; }
  int y = a.j - b.j; if (y == 1) { a.walls[0] = false; b.walls[2] = false; } else if (y == -1) { a.walls[2] = false; b.walls[0] = false; }
}

class Player {
  PVector pos; Player(int x, int y) { pos = new PVector(x, y); }
  void show() { fill(255, 255, 0); noStroke(); ellipse(pos.x * w + w/2, pos.y * w + w/2, w*0.6, w*0.6); }
}

class Cell {
  int i, j, zoneID; boolean[] walls = {true, true, true, true};
  boolean visited = false, isAnchor = false; int portalType = 0; float opacity = 0;
  Cell(int i, int j, int z) { this.i = i; this.j = j; this.zoneID = z; }
  void fade() { if (opacity > 0) opacity -= 1.0; }
  Cell checkNeighbors() {
    ArrayList<Cell> n = new ArrayList<Cell>(); int[][] d = {{0,-1}, {1,0}, {0,1}, {-1,0}};
    for (int[] dir : d) {
      int nx = i + dir[0], ny = j + dir[1];
      if (nx >= 0 && nx < cols && ny >= 0 && ny < rows) {
        Cell neighbor = grid.get(index(nx, ny)); if (!neighbor.visited && neighbor.zoneID == zoneID) n.add(neighbor);
      }
    }
    return (n.size() > 0) ? n.get(floor(random(n.size()))) : null;
  }
  void show() {
    int x = i * w; int y = j * w; float baseOp = max(opacity, 30); 
    if (portalType == 1) fill(0, 100, 255, baseOp);
    else if (portalType == 2) fill(255, 120, 0, baseOp);
    else if (this == goalCell) fill(0, 255, 100, baseOp);
    else if (isAnchor) { fill(0, 80, 0, opacity * 0.8); noStroke(); rect(x + 2, y + 2, w - 4, w - 4); }
    if (portalType > 0 || this == goalCell) { noStroke(); rect(x, y, w, w); }
    if (isAnchor && opacity > 20) { stroke(0, 255, 100, min(opacity + 150, 255)); strokeWeight(3); }
    else { stroke(0, 150, 255, opacity); strokeWeight(1.5); }
    if (walls[0]) line(x, y, x + w, y); if (walls[1]) line(x + w, y, x + w, y + w); if (walls[2]) line(x + w, y + w, x, y + w); if (walls[3]) line(x, y + w, x, y);
  }
}

// Один общий ящик без перегородок, крупные части - из трёх сегментов (стол 220 x 220).
// z = 0 - верх крышки, пульт на передней стенке (y < 0).
// Приёмная ось (0,0), источник (330,0), пруток идёт вдоль переда (y = -72).
use <flat.scad>

part = "assembly"; // [assembly, tray1, tray2, tray3, lid1, lid2, lid3, motor_mount, servo_post, sensor_post, turntable, coupler, sleeve, spacer, arm]
show = "all";      // all | tray | lid | towers | rotor

X0 = -110; L = 550/3; D = 216;       // начало, длина секции, глубина
wall = 2.4; lid_t = 5; bottom = -114; floor_top = -111.6;
src_x = 330;
gz = 40.5;                           // середина катушки над крышкой
pivot = [135, -25]; sensor_at = [195, -72];
arm_l = 50;
$fn = 56;
e = 0.01;
rim = 4; rim_w = 8;   // фланцы стыков лотка
lap = 10;             // нахлёст крышки (вполтолщины)

function x_of(i) = X0 + (i - 1) * L;
module at_servo()  { translate([pivot[0], pivot[1], 0]) rotate([0, 0, -90]) children(); }
module at_sensor() { translate([sensor_at[0], sensor_at[1], 0]) rotate([0, 0, -90]) children(); }
servo_feet  = [for (x = [-24, 24], y = [-22, 22]) [x, y]];
sensor_feet = [for (x = [-32, 0], y = [-24, 24]) [x, y]];

// ---------- Лоток ----------
module posts(i) {
  for (x = [x_of(i) + 6, x_of(i) + L - 6], y = [-D/2 + 6, D/2 - 6]) translate([x, y, 0]) children();
}
module left_posts(i) { for (y = [-D/2 + 6, D/2 - 6]) translate([x_of(i) + 6, y, 0]) children(); }
module front(x, z) { translate([x, -D/2, z]) children(); }   // точка на передней стенке
module back(x, z)  { translate([x, D/2, z]) children(); }
module ycyl(d, h) { rotate([-90, 0, 0]) cylinder(d = d, h = h); }

mega_holes = [[15.24, 50.8], [66.04, 35.56], [66.04, 7.62], [13.97, 2.54], [96.52, 2.54], [90.17, 50.8]]; // [u, v]
mega_x = 90;

module tray(i) {
  x = x_of(i);
  difference() {
    union() {
      difference() {
        translate([x, -D/2, bottom]) cube([L, D, -lid_t - bottom]);
        // торцевые стенки только по краям ящика - внутри он общий
        x1 = i == 1 ? x + wall : x - 1;
        x2 = i == 3 ? x + L - wall : x + L + 1;
        translate([x1, -D/2 + wall, floor_top]) cube([x2 - x1, D - 2*wall, 130]);
      }
      // фланцы на стыках: по дну, передней и задней стенкам
      for (fx = concat(i > 1 ? [x] : [], i < 3 ? [x + L - rim] : [])) difference() {
        translate([fx, -D/2 + wall - e, floor_top - e]) cube([rim, D - 2*wall + 2*e, -8.5 - floor_top]);
        translate([fx - 1, -D/2 + wall + rim_w, floor_top + rim_w]) cube([rim + 2, D - 2*wall - 2*rim_w, 130]);
      }
      posts(i) translate([0, 0, bottom]) cylinder(d = 10, h = -lid_t - bottom);
      if (i == 2) {
        for (h = mega_holes) translate([mega_x + h[1], D/2 - wall - 0.3 - h[0], floor_top - e]) cylinder(d = 6.5, h = 5);
        // бобышки джойстика (KY-023: отверстия примерно 26.5 x 20)
        for (dx = [-13.25, 13.25], dz = [-10, 10]) front(225 + dx, -55 + dz) translate([0, wall - e, 0]) ycyl(6, 10);
      }
    }
    // винты крышки
    posts(i) translate([0, 0, -lid_t - 14]) cylinder(d = 2.7, h = 15);
    // болты M3 на стыках сегментов
    for (px = concat(i > 1 ? [x] : [], i < 3 ? [x + L] : [])) translate([px - 6, 0, 0]) {
      for (y = [-1, 1], z = [-90, -25]) translate([0, y*(D/2 - wall - 4.5), z]) rotate([0, 90, 0]) cylinder(d = 3.4, h = 12);
      for (y = [-40, 40]) translate([0, y, floor_top + 4]) rotate([0, 90, 0]) cylinder(d = 3.4, h = 12);
    }
    if (i == 2) {
      for (h = mega_holes) translate([mega_x + h[1], D/2 - wall - 0.3 - h[0], floor_top - 1]) cylinder(d = 2.6, h = 8);
      // LCD 2004A: окно 98 x 40, отверстия 93 x 55
      front(130, -55) translate([-49, -1, -20.2]) cube([98, wall + 2, 40.4]);
      for (dx = [-46.5, 46.5], dz = [-27.5, 27.5]) front(130 + dx, -55 + dz) translate([0, -1, 0]) ycyl(2.8, wall + 2);
      // джойстик: отверстие под стик и пилоты в бобышках
      front(225, -55) translate([0, -1, 0]) ycyl(22, wall + 2);
      for (dx = [-13.25, 13.25], dz = [-10, 10]) front(225 + dx, -55 + dz) translate([0, 2, 0]) ycyl(2.4, 14);
      // RGB-светодиод и отверстия зуммера
      front(225, -18) translate([0, -1, 0]) ycyl(8, wall + 2);
      for (dx = [-6, -2, 2, 6], dz = [-4, 0, 4]) front(225 + dx, -95 + dz) translate([0, -1, 0]) ycyl(2, wall + 2);
      // задняя стенка: USB Mega, гнездо питания, контраст экрана, вентиляция
      back(mega_x + 38 - 7, floor_top + 5) translate([0, -wall - 1, 0]) cube([14, wall + 2, 14]);
      back(180, -90) translate([0, -wall - 1, 0]) ycyl(12, wall + 2);
      back(210, -40) translate([0, -wall - 1, 0]) ycyl(7.5, wall + 2);
      for (k = [0:9]) back(95 + k*8, -50) translate([0, -wall - 1, 0]) cube([3, wall + 2, 30]);
    }
    if (i == 3) {
      // мембранная клавиатура 69 x 77: площадка под наклейку и щель под шлейф
      front(310, -55) translate([-35, -1, -39]) cube([70, 1.6, 78]);
      front(310, -55) translate([-12, -1, -38]) cube([24, wall + 2, 4]);
    }
  }
}

// ---------- Крышка ----------
module bearing_axis(cx) {   // вырезы под два 608
  translate([cx, 0, -7]) cylinder(d = 22.2, h = 8);
  translate([cx, 0, -20]) cylinder(d = 16, h = 14);
  translate([cx, 0, -27]) cylinder(d = 22.2, h = 8);
}

module lid(i) {
  x = x_of(i);
  axis = i == 1 ? 0 : i == 3 ? src_x : undef;
  lip_a = i == 1 ? x + wall + 0.3 : x + lap + 0.5;
  lip_b = i == 3 ? x + L - wall - 0.3 : x + L - rim - 0.5;
  difference() {
    union() {
      translate([x, -D/2, -lid_t]) cube([L, D, lid_t]);
      if (i < 3) translate([x + L - e, -D/2, -lid_t]) cube([lap, D, lid_t/2]);   // язычок нахлёста
      // бортик, центрирует крышку вдоль стенок
      difference() {
        translate([lip_a, -D/2 + wall + 0.3, -lid_t - 3]) cube([lip_b - lip_a, D - 2*wall - 0.6, 3 + e]);
        translate([i == 1 ? lip_a + 2 : lip_a - 1, -D/2 + wall + 2.3, -lid_t - 4])
          cube([(i == 3 ? lip_b - 2 : lip_b + 1) - (i == 1 ? lip_a + 2 : lip_a - 1), D - 2*wall - 4.6, 5]);
        posts(i) translate([0, 0, -lid_t - 4]) cylinder(d = 11, h = 5);
      }
      if (i != 2) translate([axis, 0, -26]) cylinder(d = 36, h = 26);
    }
    if (i > 1) translate([x - 1, -D/2 - 1, -lid_t - 1]) cube([lap + 1.2, D + 2, lid_t/2 + 1.1]);  // четверть
    if (i != 2) bearing_axis(axis);
    // винты в стойки лотка
    posts(i) { translate([0, 0, -lid_t - 4]) cylinder(d = 3.4, h = 12); translate([0, 0, -1.7]) cylinder(d1 = 3.4, d2 = 6.4, h = 1.7 + e); }
    if (i < 3) left_posts(i + 1) translate([0, 0, -lid_t - 4]) cylinder(d = 3.4, h = lid_t/2 + 4.2);
    // болты нахлёста (гайка снизу)
    if (i > 1) for (y = [-70, 0, 70]) translate([x + lap/2, y, 0]) {
      translate([0, 0, -lid_t - 1]) cylinder(d = 3.4, h = lid_t + 2);
      translate([0, 0, -1.7]) cylinder(d1 = 3.4, d2 = 6.4, h = 1.7 + e);
    }
    if (i < 3) for (y = [-70, 0, 70]) translate([x + L + lap/2, y, -lid_t - 1]) cylinder(d = 3.4, h = lid_t + 2);
    if (i == 1) for (a = [45:90:315]) rotate([0, 0, a]) translate([42, 0, -lid_t - e]) cylinder(d = 2.7, h = 4);
    if (i == 2) {
      at_servo()  for (p = servo_feet)  translate([p[0], p[1], -lid_t - 1]) cylinder(d = 2.7, h = lid_t + 2);
      at_sensor() for (p = sensor_feet) translate([p[0], p[1], -lid_t - 1]) cylinder(d = 2.7, h = lid_t + 2);
      for (p = [[160, 20], [172, -20]]) translate([p[0], p[1], -10]) cylinder(d = 10, h = 12);  // провода
    }
  }
}

// ---------- Крепление мотора под крышкой (ось в начале координат) ----------
module motor_mount() {
  face = -68;
  difference() {
    union() {
      translate([0, 0, face]) cylinder(d = 70, h = -lid_t - face);
      translate([0, 0, -22]) cylinder(d1 = 70, d2 = 96, h = 13);
      translate([0, 0, -9]) cylinder(d = 96, h = 9 - lid_t);
    }
    translate([0, 0, face + 5]) cylinder(d = 60, h = 70);
    translate([0, 0, face - 1]) cylinder(d = 23, h = 7);
    for (x = [-15.5, 15.5], y = [-15.5, 15.5]) translate([x, y, face - 1]) cylinder(d = 3.4, h = 7);
    for (a = [0, 180]) rotate([0, 0, a]) translate([20, -15, -58]) cube([40, 30, 28]);   // окна к муфте
    for (a = [45:90:315]) rotate([0, 0, a]) translate([42, 0, 0]) {
      translate([0, 0, -10]) cylinder(d = 3.4, h = 8);
      translate([0, 0, -30]) cylinder(d = 7, h = 21);
    }
  }
}

// ---------- Стойки на крышке ----------
module servo_post() {
  wc = gz - 5.9;
  difference() {
    union() {
      translate([-30, -28, 0]) cube([60, 56, 4]);
      translate([-11, 0, 0]) cube([22, 5, wc + 20]);
      translate([-11, 0, 0]) cube([22, 18, wc - 22]);
    }
    translate([-6.3, -1, wc - 11.7]) cube([12.6, 7, 23.4]);
    for (z = [-14, 14]) translate([0, -1, wc + z]) ycyl(1.8, 8);
    for (p = servo_feet) translate([p[0], p[1], -1]) cylinder(d = 3.4, h = 6);
  }
}

module sensor_post() {
  difference() {
    union() {
      translate([-38, -30, 0]) cube([44, 60, 4]);
      translate([-19, -13, 0]) cube([6, 26, gz + 14]);
      for (y = [-24, 18]) {
        translate([-19, y, 0]) cube([6, 6, gz + 6]);
        translate([-19, y, gz - 6]) cube([25, 6, 12]);
        translate([-19, y < 0 ? y : 5, 0]) cube([6, 19, 14]);
      }
    }
    for (y = [-5.25, 5.25]) hull() for (z = [-14, 4]) translate([-20, y, gz + z]) rotate([0, 90, 0]) cylinder(d = 1.8, h = 8);
    for (y = [-25, 17]) translate([0, y, gz]) ycyl(4.1, 8);
    for (p = sensor_feet) translate([p[0], p[1], -1]) cylinder(d = 3.4, h = 6);
  }
}

// ---------- Сборка ----------
module group(n) { if (show == "all" || show == n) children(); }
module assembly() {
  group("tray") for (i = [1:3]) tray(i);
  group("lid") for (i = [1:3]) lid(i);
  group("towers") { at_servo() servo_post(); at_sensor() sensor_post(); }
  group("rotor") {
    for (x = [0, src_x]) translate([x, 0, 1.5]) turntable();
    translate([pivot[0] - 10, pivot[1], gz]) rotate([0, 0, -90]) rotate([90, 0, 0]) arm();
  }
}

if (part == "assembly") assembly();
// всё развёрнуто для печати
for (i = [1:3]) {
  if (part == str("tray", i)) translate([-x_of(i) - L/2, 0, -bottom]) tray(i);
  if (part == str("lid", i)) translate([x_of(i) + L/2, 0, 0]) rotate([0, 180, 0]) lid(i);
}
if (part == "motor_mount") translate([0, 0, 68]) motor_mount();
if (part == "servo_post") servo_post();
if (part == "sensor_post") sensor_post();
if (part == "turntable") turntable();
if (part == "coupler") coupler();
if (part == "sleeve") sleeve();
if (part == "spacer") spacer();
if (part == "arm") translate([0, 0, 5]) mirror([0, 0, 1]) arm();

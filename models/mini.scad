// Детали мини-версии (28BYJ-48 + SG90). Стойки и конусы берутся из katushka.scad.
use <katushka.scad>

part = "motor28_stand"; // [motor28_stand, coupler, servo_post, arm]

axis_h = 120;   // как в katushka.scad
guide_h = 60;   // высота глазка укладчика
arm = 50;       // как ARM_MM в config.h
$fn = 64;
e = 0.01;

// Стойка 28BYJ-48: мотор снаружи (x < 0) утоплен в пластину, вал выше центра корпуса
module motor28_stand() {
  cz = axis_h - 8;  // центр корпуса мотора
  difference() {
    union() {
      hull() {
        translate([0, -40, 0]) cube([8, 80, 6]);
        translate([0, -24, axis_h]) cube([8, 48, 12]);
      }
      translate([-37, -40, 0]) cube([45, 80, 6]);
      for (y = [-40, 35]) hull() {
        translate([-37, y, 0]) cube([45, 5, 6]);
        translate([0, y, 0]) cube([8, 5, 70]);
      }
    }
    // корпус, уши и коробка проводов: мотор входит на 5 мм
    translate([-e, 0, cz]) rotate([0, 90, 0]) cylinder(d = 29, h = 5);
    translate([-e, -21.5, cz - 4]) cube([5, 43, 8]);
    for (y = [-17.5, 17.5]) translate([-e, y, cz]) rotate([0, 90, 0]) {
      cylinder(d = 8, h = 5);
      cylinder(d = 4.3, h = 10);
    }
    translate([-e, -9.5, cz - 19]) cube([5, 19, 12]);
    translate([-e, 0, axis_h]) rotate([0, 90, 0]) cylinder(d = 10, h = 10);  // бобышка и вал
    for (x = [-20, -32], y = [-25, 25]) translate([x, y, -e]) cylinder(d = 4.4, h = 7);
  }
}

// Муфта: вал 28BYJ (5 мм, две лыски 3 мм) -> гайка M8 на шпильке
module coupler() {
  difference() {
    cylinder(d = 20, h = 22);
    translate([0, 0, -e]) intersection() {
      cylinder(d = 5.2, h = 9);
      translate([-3, -1.6, 0]) cube([6, 3.2, 9]);
    }
    translate([0, 0, 14]) cylinder(d = 15.2, h = 9, $fn = 6);   // гайка M8
    translate([0, 0, 9]) cylinder(d = 8.5, h = 6);              // конец шпильки
  }
}

// Стойка SG90: вал сервы вертикально, ось вала — в начале координат
module servo_post() {
  h = guide_h - 12;            // верхняя плоскость, на неё ложатся уши
  difference() {
    union() {
      translate([-25, -11, 0]) cube([38, 22, h]);
      translate([-35, -22, 0]) cube([58, 44, 5]);
    }
    translate([-17.4, -6.3, h - 18]) cube([23.4, 12.6, 19]);   // корпус сервы
    translate([-17.4, -3, h - 18]) cube([40, 6, 7.8]);         // окно под разъём и провод
    for (x = [-19.6, 8.2]) translate([x, 0, h - 10]) cylinder(d = 1.8, h = 11);
    for (x = [-30, 18], y = [-16, 16]) translate([x, y, -e]) cylinder(d = 4.4, h = 6);
  }
}

// Рычаг: снизу паз под одностороннюю качалку SG90, на конце глазок для прутка
module arm() {
  difference() {
    union() {
      hull() {
        cylinder(d = 12, h = 4);
        translate([arm, 0, 0]) cylinder(d = 8, h = 4);
      }
      translate([arm - 2.5, -6, 0]) cube([5, 12, 14]);
    }
    // качалка: ступица 7.4, перо длиной 18
    translate([0, 0, -e]) cylinder(d = 7.6, h = 2);
    translate([0, 0, -e]) hull() { cylinder(d = 6, h = 2); translate([17, 0, 0]) cylinder(d = 4.4, h = 2); }
    translate([0, 0, -e]) cylinder(d = 5, h = 5);              // винт в вал
    for (x = [11, 15]) translate([x, 0, 0]) cylinder(d = 1.8, h = 5);
    // глазок: пруток идёт вдоль рычага
    translate([arm - 4, 0, 9]) rotate([0, 90, 0]) cylinder(d = 3.2, h = 8);
    translate([arm + 1, 0, 9]) rotate([0, 90, 0]) cylinder(d1 = 3.2, d2 = 6, h = 1.6);
    translate([arm - 2.6, 0, 9]) rotate([0, 90, 0]) cylinder(d1 = 6, d2 = 3.2, h = 1.6);
  }
}

if (part == "motor28_stand") translate([0, 0, 8]) rotate([0, 90, 0]) motor28_stand();
if (part == "coupler") coupler();
if (part == "servo_post") servo_post();
if (part == "arm") arm();

// --- только для картинки сборки ---
module mirrored_stand() { mirror([1, 0, 0]) bearing_stand(); }
show = "none"; // stands | rotors | electro | rods
module axis(motor) {
  if (show == "stands") { mirrored_stand(); translate([110, 0, 0]) bearing_stand(); }
  if (show == "rotors") {
    translate([3, 0, axis_h]) rotate([0, 90, 0]) cone();
    translate([75, 0, axis_h]) rotate([0, -90, 0]) cone();
  }
  if (show == "rods") translate([motor ? -36 : -10, 0, axis_h]) rotate([0, 90, 0]) cylinder(d = 8, h = motor ? 160 : 134);
}
if (show != "none") {
  axis(true);
  translate([0, 320, 0]) axis(false);
  if (show == "stands") { translate([-55, 0, 0]) motor28_stand(); translate([39, 170, 0]) rotate([0, 0, -90]) servo_post(); }
  if (show == "rotors") {
    translate([-47, 0, axis_h]) rotate([0, 90, 0]) coupler();
    translate([39, 170, guide_h + 1]) rotate([0, 0, -90]) arm();
  }
  if (show == "electro") translate([-69, -14, axis_h - 22]) cube([19, 28, 28]);
}

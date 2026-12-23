// Печатные детали перемотчика. Выберите деталь в part и нажмите F6 -> STL.
// Крепёж на фанеру/ДСП саморезами 4 мм.

part = "assembly"; // [assembly, motor_stand, bearing_stand, drive_hub, cone, trv_motor_mount, trv_end, carriage, endstop_clamp, sensor]

/* [Катушки] */
axis_h = 120;        // высота оси катушек (катушка до 220 мм)
cone_min = 30;
cone_max = 70;       // посадочные отверстия 30..70 мм
cone_h = 28;

/* [Подшипники и валы] */
brg_d = 22.2;        // 608ZZ
brg_w = 7.2;
rod_d = 8.15;        // гладкий вал 8 мм
lm8_d = 15.3;        // LM8UU
lm8_l = 24.4;
nut_d = 10.4;        // гайка T8 (цилиндрическая часть)
nut_pcd = 16;

/* [Укладчик] */
screw_h = 40;        // высота винта T8
rod_up = 35;         // вал выше винта

$fn = 64;
e = 0.01;
wall = 8;

module base_holes(xs, ys) {
  for (x = xs, y = ys) translate([x, y, -e]) {
    cylinder(d = 4.4, h = 6 + 2*e);
    translate([0, 0, 3]) cylinder(d1 = 4.4, d2 = 8.6, h = 3 + 2*e);
  }
}

module nema_holes(t) {  // ось отверстий вдоль X
  rotate([0, 90, 0]) {
    translate([0, 0, -e]) cylinder(d = 23, h = t + 2*e);
    for (a = [-15.5, 15.5], b = [-15.5, 15.5])
      translate([a, b, -e]) {
        cylinder(d = 3.4, h = t + 2*e);
        translate([0, 0, t - 3]) cylinder(d = 6.2, h = 3 + 2*e);  // головки M3
      }
  }
}

// Стойка: пластина в плоскости YZ (x = 0..wall), подошва уходит в сторону side
module stand_body(h, top_w, side) {
  w = 80;
  difference() {
    union() {
      hull() {
        translate([0, -w/2, 0]) cube([wall, w, 6]);
        translate([0, -top_w/2, h - e]) cube([wall, top_w, top_w/2]);
      }
      translate([side > 0 ? 0 : wall - 45, -w/2, 0]) cube([45, w, 6]);
      for (y = [-w/2, w/2 - 5]) translate([0, y, 0]) hull() {
        translate([side > 0 ? 0 : wall - 45, 0, 0]) cube([45, 5, 6]);
        translate([0, side > 0 ? 0 : 0, 0]) cube([wall, 5, h*0.6]);
      }
    }
    base_holes([side > 0 ? wall + 20 : -20], [-25, 25]);
    base_holes([side > 0 ? wall + 32 : -32], [-25, 25]);
  }
}

// Мотор крепится снаружи (x < 0), вал смотрит в +X, подошва наружу (под мотор)
module motor_stand() {
  difference() {
    stand_body(axis_h, 46, -1);
    translate([0, 0, axis_h]) nema_holes(wall);
  }
}

// Гнездо 608 открыто в сторону катушки (-X)
module bearing_stand() {
  difference() {
    stand_body(axis_h, 36, 1);
    translate([-e, 0, axis_h]) rotate([0, 90, 0]) cylinder(d = brg_d, h = brg_w);
    translate([0, 0, axis_h]) rotate([0, 90, 0]) cylinder(d = 14, h = wall + 2*e);
  }
}

// Ступица на вал NEMA17 (5 мм с лыской). Палец M5 входит в отверстие щеки катушки.
module drive_hub() {
  difference() {
    union() {
      cylinder(d = 90, h = 6);
      translate([0, 0, 6]) cylinder(d1 = cone_max, d2 = cone_min, h = cone_h);
    }
    // D-образное отверстие под вал
    translate([0, 0, -e]) difference() {
      cylinder(d = 5.25, h = 20);
      translate([2.15, -3, -e]) cube([3, 6, 21]);
    }
    // стопорный винт M3 + карман под гайку
    translate([0, 0, 9]) rotate([0, 90, 0]) cylinder(d = 3.3, h = cone_max);
    translate([5, -2.85, -e]) cube([2.6, 5.7, 12]);
    // паз под палец (радиус 36..39 мм)
    hull() for (r = [36, 39]) translate([0, r, -e]) cylinder(d = 5.2, h = 8);
    hull() for (r = [36, 39]) translate([0, r, -e]) cylinder(d = 9.4, h = 3.5, $fn = 6);
  }
}

// Свободный конус на шпильку M8 (гайки с широкой стороны и/или 2 гайки-стопора)
module cone() {
  difference() {
    union() {
      cylinder(d = cone_max + 6, h = 3);
      translate([0, 0, 3]) cylinder(d1 = cone_max, d2 = cone_min, h = cone_h);
    }
    translate([0, 0, -e]) cylinder(d = 8.4, h = cone_h + 4);
    translate([0, 0, -e]) cylinder(d = 15.2, h = 7, $fn = 6);  // гайка M8
  }
}

trv_w = 50;
trv_top = screw_h + rod_up + 10;

module trv_plate(t) {
  translate([0, -trv_w/2, 0]) cube([t, trv_w, trv_top]);
}

// Мотор укладчика слева (x < 0), вал в +X
module trv_motor_mount() {
  difference() {
    union() {
      trv_plate(wall);
      translate([0, -trv_w/2 - 16, 0]) cube([wall + 14, trv_w + 32, 6]);
    }
    translate([0, 0, screw_h]) nema_holes(wall);
    translate([2, 0, screw_h + rod_up]) rotate([0, 90, 0]) cylinder(d = rod_d, h = wall);
    base_holes([11], [-33, 33]);
  }
}

// Опора дальнего конца: 608 для винта + гнездо вала
module trv_end() {
  difference() {
    union() {
      trv_plate(10);
      translate([-14, -trv_w/2 - 16, 0]) cube([24, trv_w + 32, 6]);
    }
    translate([-e, 0, screw_h]) rotate([0, 90, 0]) cylinder(d = brg_d, h = brg_w);
    translate([0, 0, screw_h]) rotate([0, 90, 0]) cylinder(d = 14, h = 11);
    translate([-e, 0, screw_h + rod_up]) rotate([0, 90, 0]) cylinder(d = rod_d, h = 7);
    base_holes([-7], [-33, 33]);
  }
}

// Каретка. Начало координат: ось винта, x = 0..lm8_l
module carriage() {
  difference() {
    union() {
      translate([0, -13, -13]) cube([lm8_l + 2, 26, rod_up + 26]);
      // рожок с прутковым глазком
      translate([(lm8_l + 2)/2 - 6, -13, rod_up + 12]) cube([12, 26, 14]);
    }
    // гайка T8 с фланцем (фланец на левом торце)
    translate([-e, 0, 0]) rotate([0, 90, 0]) cylinder(d = nut_d, h = lm8_l + 3);
    for (a = [45, 135, 225, 315])
      translate([-e, cos(a)*nut_pcd/2, sin(a)*nut_pcd/2]) rotate([0, 90, 0]) cylinder(d = 2.8, h = 12);
    // LM8UU
    translate([-e, 0, rod_up]) rotate([0, 90, 0]) cylinder(d = lm8_d, h = lm8_l + 0.6);  // вставляется слева
    translate([-e, 0, rod_up]) rotate([0, 90, 0]) cylinder(d = 10, h = lm8_l + 3);
    // глазок: прут идёт по Y; под трубку PTFE 4 мм
    translate([(lm8_l + 2)/2, -14, rod_up + 20]) rotate([-90, 0, 0]) cylinder(d = 4.1, h = 28);
    translate([(lm8_l + 2)/2, 13 - 3, rod_up + 20]) rotate([-90, 0, 0]) cylinder(d1 = 4.1, d2 = 8, h = 3 + e);
  }
}

// Хомут на вал с микропереключателем (SS-5GL / KW11-3Z, отверстия 9.5 мм)
module endstop_clamp() {
  difference() {
    union() {
      translate([0, -9, -9]) cube([8, 18, 18]);
      translate([0, -9, -22]) cube([8, 18, 14]);
    }
    translate([-e, 0, 0]) rotate([0, 90, 0]) cylinder(d = rod_d, h = 9);
    translate([-e, -1, 0]) cube([9, 2, 10]);                              // разрез
    translate([4, -10, 6.4]) rotate([-90, 0, 0]) cylinder(d = 2.8, h = 20); // стяжка M3
    translate([4, -10, 6.4]) rotate([-90, 0, 0]) cylinder(d = 3.4, h = 10);
    for (y = [-4.75, 4.75]) translate([-e, y, -17]) rotate([0, 90, 0]) cylinder(d = 2.0, h = 9);
  }
}

// Датчик прутка: прут идёт по Y на высоте 20 мм и жмёт рычаг переключателя
module sensor() {
  difference() {
    union() {
      translate([-10, -20, 0]) cube([20, 40, 24]);
      translate([-20, -8, 0]) cube([40, 16, 6]);
    }
    translate([0, -21, 20]) rotate([-90, 0, 0]) cylinder(d = 2.4, h = 42);
    for (y = [-21, 11]) translate([0, y, 20]) rotate([-90, 0, 0]) cylinder(d = 4.1, h = 10);  // PTFE
    // окно под переключатель: вставляется сбоку (+X), рычаг ровно под прутком
    translate([-3.4, -11, 5]) cube([15, 22, 18]);
    // пазы под винты M2x16: можно подвигать переключатель по высоте
    for (y = [-4.75, 4.75]) hull() for (z = [9, 11.5])
      translate([-11, y, z]) rotate([0, 90, 0]) cylinder(d = 2.2, h = 8);
    base_holes([-15, 15], [0]);
  }
}

// ---------- Сборка (только для просмотра) ----------
module motor_dummy() { translate([-40, -21, -21]) cube([40, 42, 42]); rotate([0, 90, 0]) cylinder(d = 5, h = 24); }
module spool_dummy(w = 66) {
  rotate([0, 90, 0]) {
    for (z = [0, w - 4]) translate([0, 0, z]) difference() { cylinder(d = 200, h = 4); cylinder(d = 54, h = 5); }
    difference() { cylinder(d = 100, h = w); translate([0, 0, -1]) cylinder(d = 54, h = w + 2); }
  }
}

sx = 7;                  // левая щека катушки
tail_x = sx + 66 + 40;   // стойка с подшипником
trv_x = -70;             // стенка мотора укладчика
show = "all";            // all | stands | rotors | traverse | hardware | spools

module group(name) { if (show == "all" || show == name) children(); }

module target_axis() {
  group("stands") { translate([-wall, 0, 0]) motor_stand(); translate([tail_x, 0, 0]) bearing_stand(); }
  group("hardware") { translate([-wall, 0, axis_h]) motor_dummy(); translate([sx, 0, axis_h]) rotate([0, 90, 0]) cylinder(d = 8, h = tail_x - sx + 15); }
  group("rotors") {
    translate([sx - 6, 0, axis_h]) rotate([0, 90, 0]) drive_hub();
    translate([sx + 66 + 3, 0, axis_h]) rotate([0, -90, 0]) cone();
  }
  group("spools") translate([sx, 0, axis_h]) spool_dummy();
}

module source_axis() {
  group("stands") { translate([-wall, 0, 0]) mirror([1, 0, 0]) translate([-wall, 0, 0]) bearing_stand(); translate([tail_x, 0, 0]) bearing_stand(); }
  group("hardware") translate([-wall, 0, axis_h]) rotate([0, 90, 0]) cylinder(d = 8, h = tail_x + 2*wall);
  group("rotors") {
    translate([sx - 3, 0, axis_h]) rotate([0, 90, 0]) cone();
    translate([sx + 66 + 3, 0, axis_h]) rotate([0, -90, 0]) cone();
  }
  group("spools") translate([sx, 0, axis_h]) spool_dummy();
}

module traverse() {
  translate([trv_x, 130, 0]) {
    group("traverse") {
      trv_motor_mount();
      translate([215, 0, 0]) trv_end();
      translate([95, 0, screw_h]) carriage();
      translate([42, 0, screw_h + rod_up]) endstop_clamp();
    }
    group("hardware") {
      translate([0, 0, screw_h]) motor_dummy();
      translate([24, 0, screw_h]) rotate([0, 90, 0]) cylinder(d = 8, h = 198);
      translate([wall - 6, 0, screw_h]) translate([14, 0, 0]) rotate([0, 90, 0]) cylinder(d = 19, h = 25);
      translate([2, 0, screw_h + rod_up]) rotate([0, 90, 0]) cylinder(d = 8, h = 219);
    }
  }
}

module assembly() {
  target_axis();
  translate([0, 320, 0]) source_axis();
  traverse();
  group("traverse") translate([sx + 33, 185, 0]) sensor();
}

if (part == "assembly") assembly();
if (part == "motor_stand") translate([0, 0, wall]) rotate([0, 90, 0]) motor_stand();   // на пластину
if (part == "bearing_stand") rotate([0, -90, 0]) bearing_stand();
if (part == "drive_hub") drive_hub();
if (part == "cone") cone();
if (part == "trv_motor_mount") trv_motor_mount();
if (part == "trv_end") trv_end();
if (part == "carriage") translate([0, 0, lm8_l + 2]) rotate([0, 90, 0]) carriage();
if (part == "endstop_clamp") rotate([0, -90, 0]) endstop_clamp();
if (part == "sensor") sensor();

// Всё на одном основании: катушки плашмя, мотор в тумбе под приёмной катушкой.
// z = 0 - верх фанеры. Ось приёмной катушки (0,0), катушка-источник (0,330).
part = "assembly"; // [assembly, base, head, turntable, coupler, sleeve, spacer, servo_tower, arm, sensor_tower]
show = "all";      // для картинки: all | print | rotor | metal | spools

/* [Подшипники и болт M8x60] */
brg_d = 22.2;
brg_w = 7;
m8_hex = 15.3;     // описанный диаметр кармана под гайку/головку M8

/* [Катушка] */
hub_d = 51.6;      // отверстия катушек 52..53 мм
table_d = 130;
spool_z = 115.5;   // низ катушки
guide_z = 148.5;   // середина катушки: высота прутка

/* [Укладчик] */
arm_l = 50;        // как ARM_MM в config.h
pivot_x = 25;
guide_x = pivot_x + 47;
trv_y = 120;
sensor_y = 180;
src_y = 330;

$fn = 72;
e = 0.01;

// Тумба: внизу квадратное гнездо NEMA17, на полке крепится мотор
module base() {
  difference() {
    union() {
      cylinder(d = 90, h = 78);
      cylinder(d = 118, h = 5);
    }
    translate([-21.4, -21.4, -e]) cube([42.8, 42.8, 40 + e]);     // мотор
    translate([15, -9, -e]) cube([50, 18, 12]);                   // провод
    translate([0, 0, 39]) cylinder(d = 23, h = 7);                // бобышка и вал
    for (x = [-15.5, 15.5], y = [-15.5, 15.5])
      translate([x, y, 39]) cylinder(d = 3.4, h = 7);
    translate([0, 0, 45]) cylinder(d = 74, h = 40);
    for (a = [90, 270]) rotate([0, 0, a]) translate([20, -15, 49]) cube([40, 30, 16]);  // окна
    for (a = [0, 135, 225]) rotate([0, 0, a]) translate([30, 0, 74]) rotate([0, 90, 0]) cylinder(d = 3.4, h = 20);
    for (a = [45:90:315]) rotate([0, 0, a]) translate([52, 0, -e]) cylinder(d = 4.4, h = 7);
  }
}

// Подшипниковая крышка: z 70..108 (низ - юбка внутрь тумбы)
module head() {
  difference() {
    union() {
      translate([0, 0, 78]) cylinder(d = 90, h = 30);
      translate([0, 0, 70]) cylinder(d = 73.6, h = 8 + e);
    }
    translate([0, 0, 69]) cylinder(d = 62, h = 9);
    translate([0, 0, 78 - e]) cylinder(d = brg_d, h = 4 + brg_w);      // нижний 608 (снизу)
    translate([0, 0, 88]) cylinder(d = 16, h = 15);
    translate([0, 0, 108 - brg_w]) cylinder(d = brg_d, h = brg_w + 1); // верхний 608
    for (a = [0, 135, 225]) rotate([0, 0, a]) translate([28, 0, 74]) rotate([0, 90, 0]) cylinder(d = 2.8, h = 12);
  }
}

// Диск под катушку. Головка болта M8 утоплена сверху.
module turntable() {
  difference() {
    union() {
      cylinder(d = table_d, h = 6);
      cylinder(d = hub_d, h = 23);
      translate([0, 0, 23]) cylinder(d1 = hub_d, d2 = hub_d - 6, h = 3);
    }
    translate([0, 0, -e]) cylinder(d = 8.3, h = 30);
    translate([0, 0, 15.5]) cylinder(d = m8_hex, h = 12, $fn = 6);
  }
}

// Муфта: вал NEMA17 (5 мм с лыской) -> гайка на конце болта M8
module coupler() {
  difference() {
    cylinder(d = 20, h = 30);
    translate([0, 0, -e]) difference() {
      cylinder(d = 5.2, h = 22);
      translate([2.15, -3, -e]) cube([3, 6, 23]);
    }
    translate([0, 0, 22]) cylinder(d = m8_hex, h = 9, $fn = 6);
  }
}

module tube(h) { difference() { cylinder(d = 11.5, h = h); translate([0, 0, -e]) cylinder(d = 8.3, h = h + 1); } }
module sleeve() { tube(12); }   // между подшипниками
module spacer() { tube(1.5); }  // между верхним подшипником и диском

module foot(w, d) {
  difference() {
    translate([-w/2, -d/2, 0]) cube([w, d, 5]);
    for (x = [-w/2 + 6, w/2 - 6], y = [-d/2 + 6, d/2 - 6]) translate([x, y, -e]) cylinder(d = 4.4, h = 6);
  }
}

// Стойка сервы MG90S/SG90: ось сервы горизонтальна, смотрит в -Y. Начало - под осью.
module servo_tower() {
  wc = guide_z - 5.9;  // центр окна: вал смещён от середины корпуса
  foot(60, 56);
  difference() {
    union() {
      translate([-11, 0, 0]) cube([22, 5, wc + 20]);
      translate([-11, 0, 0]) cube([22, 18, wc - 22]);
      for (x = [-11, 7]) hull() {
        translate([x, -22, 0]) cube([4, 44, 5]);
        translate([x, 0, 0]) cube([4, 5, 70]);
      }
    }
    translate([-6.3, -1, wc - 11.7]) cube([12.6, 7, 23.4]);
    for (z = [-14, 14]) translate([0, -1, wc + z]) rotate([-90, 0, 0]) cylinder(d = 1.8, h = 8);
  }
}

// Рычаг в плоскости печати; паз под одностороннюю качалку - снизу
module arm() {
  difference() {
    hull() {
      cylinder(d = 12, h = 5);
      translate([arm_l, 0, 0]) cylinder(d = 11, h = 5);
    }
    translate([0, 0, -e]) cylinder(d = 7.6, h = 2.5);
    translate([0, 0, -e]) hull() { cylinder(d = 6, h = 2.5); translate([17, 0, 0]) cylinder(d = 4.4, h = 2.5); }
    translate([0, 0, -e]) cylinder(d = 5, h = 6);
    for (x = [11, 15]) translate([x, 0, 0]) cylinder(d = 1.8, h = 6);
    translate([arm_l, 0, -e]) cylinder(d = 3.2, h = 6);
    translate([arm_l, 0, -e]) cylinder(d1 = 6, d2 = 3.2, h = 1.6);
    translate([arm_l, 0, 3.4 + e]) cylinder(d1 = 3.2, d2 = 6, h = 1.6);
  }
}

// Стойка KY-010. Начало координат - под прутком, пруток идёт по Y.
// Плата - на стенке x = -13, пазы дают подстройку по высоте.
module sensor_tower() {
  translate([-16, 0, 0]) foot(44, 60);
  difference() {
    translate([-19, -13, 0]) cube([6, 26, guide_z + 14]);
    for (y = [-5.25, 5.25]) hull() for (z = [-14, 4])
      translate([-20, y, guide_z + z]) rotate([0, 90, 0]) cylinder(d = 1.8, h = 8);
  }
  // два направляющих глазка под трубку PTFE
  for (y = [-24, 18]) difference() {
    union() {
      translate([-19, y, 0]) cube([6, 6, guide_z + 6]);
      translate([-19, y, guide_z - 6]) cube([25, 6, 12]);
      translate([-19, y < 0 ? y : 5, 0]) cube([6, 19, 20]);
    }
    translate([0, y - 1, guide_z]) rotate([-90, 0, 0]) cylinder(d = 4.1, h = 8);
  }
}

// ---------- Сборка ----------
module group(n) { if (show == "all" || show == n) children(); }
module spool() {
  translate([0, 0, spool_z]) difference() {
    union() {
      for (z = [0, 62]) translate([0, 0, z]) cylinder(d = 200, h = 4);
      cylinder(d = 90, h = 66);
    }
    translate([0, 0, -1]) cylinder(d = 52.5, h = 68);
  }
}
module axis(motor) {
  group("print") { base(); head(); }
  group("rotor") translate([0, 0, 109.5]) turntable();
  group("metal") {
    if (motor) translate([-21, -21, 0]) cube([42, 42, 40]);
    translate([0, 0, 65]) cylinder(d = 8, h = 60);
  }
  group("spools") spool();
}
module assembly() {
  axis(true);
  translate([0, src_y, 0]) axis(false);
  group("print") {
    translate([pivot_x, trv_y, 0]) servo_tower();
    translate([guide_x, sensor_y, 0]) sensor_tower();
  }
  group("rotor") translate([pivot_x, trv_y - 10, guide_z]) rotate([90, 0, 0]) arm();
  group("metal") translate([pivot_x - 6, trv_y - 4, guide_z - 17]) cube([12, 20, 23]);
}

if (part == "assembly") assembly();
if (part == "base") base();
if (part == "head") translate([0, 0, 108]) mirror([0, 0, 1]) head();   // верхом на стол
if (part == "turntable") turntable();
if (part == "coupler") coupler();
if (part == "sleeve") sleeve();
if (part == "spacer") spacer();
if (part == "servo_tower") servo_tower();
if (part == "arm") translate([0, 0, 5]) mirror([0, 0, 1]) arm();   // пазом вверх
if (part == "sensor_tower") sensor_tower();

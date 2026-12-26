// Один общий ящик без перегородок, крупные части - из трёх сегментов (стол 220 x 220).
// Снизу отсек электроники, сверху отсек катушек под откидной крышкой.
// z = 0 - верх средней панели (deck), наклонный пульт перед передней стенкой (y < 0).
// Приёмная ось (0,0), источник (330,0), пруток идёт вдоль переда (y = -72).
use <flat.scad>

part = "assembly"; // [assembly, tray1, tray2, tray3, deck1, deck2, deck3, wall1, wall2, wall3, cover1, cover2, cover3, hinge_wall, hinge_cover, joy_clamp, console, motor_mount, servo_post, sensor_post, turntable, coupler, sleeve, spacer, arm, glass_plug]
show = "all";      // all | tray | deck | towers | rotor | walls | cover | console | glass
open_deg = 105;      // угол открытия крышки на картинке

X0 = -110; L = 550/3; D = 216;       // начало, длина секции, глубина
wall = 2.4; lid_t = 5; bottom = -114; floor_top = -111.6;
src_x = 330;
gz = 40.5;                           // середина катушки над крышкой
pivot = [135, -25]; sensor_at = [195, -72];
arm_l = 50;
$fn = 56;
e = 0.01;
rim = 4; rim_w = 8;   // фланцы стыков лотка
lap = 10;             // нахлёст панели (вполтолщины)
H = 90; cover_t = 3;  // высота отсека катушек и толщина крышки
hinge_x = [-55, 385]; axis_y = D/2 + 4;
keypad = [40, 44];    // плата клавиатуры 4x4, ширина x высота
tilt = 30;            // наклон пульта от вертикали, градусы
con_w = 216; con_top = -12; con_d = 14; con_len = 80; con_x = 165; con_t = 3;
glass = [314, 227.5]; // кусок оргстекла; лежит сверху на крышке, спереди выступает
win_x = [con_x - glass[0]/2 + 30, con_x + glass[0]/2 - 30]; win_y = 93;
joy = [34.5, 27];     // плата джойстика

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
      }
    }
    // винты панели
    posts(i) translate([0, 0, -lid_t - 14]) cylinder(d = 2.7, h = 15);
    // болты M3 на стыках сегментов
    for (px = concat(i > 1 ? [x] : [], i < 3 ? [x + L] : [])) translate([px - 6, 0, 0]) {
      for (y = [-1, 1], z = [-90, -25]) translate([0, y*(D/2 - wall - 4.5), z]) rotate([0, 90, 0]) cylinder(d = 3.4, h = 12);
      for (y = [-40, 40]) translate([0, y, floor_top + 4]) rotate([0, 90, 0]) cylinder(d = 3.4, h = 12);
    }
    if (i == 2) {
      for (h = mega_holes) translate([mega_x + h[1], D/2 - wall - 0.3 - h[0], floor_top - 1]) cylinder(d = 2.6, h = 8);
      // окно для проводов пульта и винты, которыми он держится (изнутри)
      front(105, -68) translate([0, -1, 0]) cube([120, wall + 2, 38]);
      for (dx = [-82, 82], z = [-18, -74]) front(con_x + dx, z) translate([0, -1, 0]) ycyl(3.4, wall + 2);
      // задняя стенка: USB Mega, гнездо питания, контраст экрана, вентиляция
      back(mega_x + 38 - 7, floor_top + 5) translate([0, -wall - 1, 0]) cube([14, wall + 2, 14]);
      back(180, -90) translate([0, -wall - 1, 0]) ycyl(12, wall + 2);
      back(210, -40) translate([0, -wall - 1, 0]) ycyl(7.5, wall + 2);
      for (k = [0:9]) back(95 + k*8, -50) translate([0, -wall - 1, 0]) cube([3, wall + 2, 30]);
    }
  }
}

// ---------- Крышка ----------
module bearing_axis(cx) {   // вырезы под два 608
  translate([cx, 0, -7]) cylinder(d = 22.2, h = 8);
  translate([cx, 0, -20]) cylinder(d = 16, h = 14);
  translate([cx, 0, -27]) cylinder(d = 22.2, h = 8);
}

// ---------- Наклонный пульт ----------
con_h = con_len * cos(tilt);
con_out = con_len * sin(tilt);
// внутренняя система панели: x - вправо, y - вверх по панели, z - наружу
module on_panel() {
  translate([con_x, -D/2 - con_d - con_out/2, con_top - con_h/2]) rotate([90 - tilt, 0, 0]) children();
}
module side_profile() {   // (y, z)
  polygon([[-D/2, con_top], [-D/2 - con_d, con_top], [-D/2 - con_d - con_out, con_top - con_h], [-D/2, con_top - con_h]]);
}
module prism(x0, w) { translate([x0, 0, 0]) rotate([90, 0, 90]) linear_extrude(w) children(); }

module console() {
  difference() {
    union() {
      difference() {
        prism(con_x - con_w/2, con_w) side_profile();
        prism(con_x - con_w/2 + con_t, con_w - 2*con_t)
          offset(delta = -con_t) polygon([[-D/2 + 20, con_top], [-D/2 - con_d, con_top], [-D/2 - con_d - con_out, con_top - con_h], [-D/2 + 20, con_top - con_h]]);
      }
      // бобышки под винты к ящику
      for (dx = [-82, 82], z = [con_top - 12, con_top - con_h]) translate([con_x + dx - 5, -D/2 - 10, z]) cube([10, 10, 12]);
      on_panel() {
        // стойки экрана
        for (dx = [-46.5, 46.5], dy = [-27.5, 27.5]) translate([-53 + dx, dy, -con_t - 4]) cylinder(d = 7, h = 4 + e);
        // джойстик: упоры под углы платы, направляющие и бобышки прижима
        for (dx = [-1, 1], dy = [-1, 1]) {
          translate([26 + dx*(joy[0]/2 - 2), dy*(joy[1]/2 - 2), -con_t - 10]) cylinder(d = 3.5, h = 10 + e);
          translate([26 + dx*(joy[0]/2 + 1) - 0.8, dy*(joy[1]/2 - 2) - 2, -con_t - 12]) cube([1.6, 4, 12 + e]);
        }
        for (dy = [-17.5, 17.5]) translate([26, dy, -con_t - 11.6]) cylinder(d = 7, h = 11.6 + e);
      }
    }
    for (dx = [-82, 82], z = [con_top - 18, -74]) translate([con_x + dx, -D/2 - 9, z]) ycyl(2.7, 10);
    on_panel() {
      // LCD 2004A
      translate([-53 - 49, -20.2, -10]) cube([98, 40.4, 20]);
      for (dx = [-46.5, 46.5], dy = [-27.5, 27.5]) translate([-53 + dx, dy, -12]) cylinder(d = 3.2, h = 24);
      // джойстик
      translate([26, 0, -10]) cylinder(d = 22, h = 20);
      for (dy = [-17.5, 17.5]) translate([26, dy, -con_t - 13]) cylinder(d = 2.7, h = 12);
      // RGB и зуммер
      translate([26, 31, -10]) cylinder(d = 8, h = 20);
      for (dx = [-6, -2, 2, 6], dy = [-4, 0, 4]) translate([26 + dx, -30 + dy, -10]) cylinder(d = 2, h = 20);
      // плата клавиатуры в углублении, провода - в щель у нижнего края
      translate([77 - keypad[0]/2 - 0.3, -keypad[1]/2 - 0.3, -1.5]) cube([keypad[0] + 0.6, keypad[1] + 0.6, 5]);
      translate([77 - 15, -keypad[1]/2 + 1, -10]) cube([30, 5, 20]);
    }
  }
}

module deck(i) {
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
    for (p = wall_tabs(i)) translate([p[0], p[1], -lid_t - 1]) cylinder(d = 2.7, h = lid_t + 2);  // стенки отсека
    if (i == 1) for (a = [45:90:315]) rotate([0, 0, a]) translate([42, 0, -lid_t - e]) cylinder(d = 2.7, h = 4);
    if (i == 2) {
      at_servo()  for (p = servo_feet)  translate([p[0], p[1], -lid_t - 1]) cylinder(d = 2.7, h = lid_t + 2);
      at_sensor() for (p = sensor_feet) translate([p[0], p[1], -lid_t - 1]) cylinder(d = 2.7, h = lid_t + 2);
      for (p = [[160, 20], [172, -20]]) translate([p[0], p[1], -10]) cylinder(d = 10, h = 12);  // провода
    }
  }
}

// ---------- Отсек катушек ----------
function wall_tabs(i) = [for (x = [x_of(i) + 22, x_of(i) + L - 22], y = [-1, 1]) [x, y*(D/2 - wall - 6)]];

module spool_wall(i) {
  x = x_of(i);
  difference() {
    union() {
      difference() {
        translate([x, -D/2, 0]) cube([L, D, H]);
        x1 = i == 1 ? x + wall : x - 1;
        x2 = i == 3 ? x + L - wall : x + L + 1;
        translate([x1, -D/2 + wall, -1]) cube([x2 - x1, D - 2*wall, H + 2]);
      }
      for (fx = concat(i > 1 ? [x] : [], i < 3 ? [x + L - rim] : []), y = [-D/2 + wall - e, D/2 - wall - 8 + e])
        translate([fx, y, 0]) cube([rim, 8, H - 6]);
      for (p = wall_tabs(i)) translate([p[0] - 6, p[1] - 6, 0]) cube([12, 12, 4]);
    }
    for (p = wall_tabs(i)) translate([p[0], p[1], -1]) cylinder(d = 3.4, h = 6);
    for (px = concat(i > 1 ? [x] : [], i < 3 ? [x + L] : []), y = [-1, 1], z = [20, 70])
      translate([px - 6, y*(D/2 - wall - 4.5), z]) rotate([0, 90, 0]) cylinder(d = 3.4, h = 12);
    for (hx = hinge_x, dx = [-15, 15]) translate([hx + dx, D/2 - wall - 1, H - 17]) ycyl(3.4, wall + 2);
    if (i == 2) translate([(x + L/2), -D/2 - 1, H]) ycyl(26, wall + 2);   // выемка под пальцы
  }
}

module cover(i) {
  x = x_of(i);
  a = i == 1 ? x + wall + 0.4 : x + rim + 0.5;
  b = i == 3 ? x + L - wall - 0.4 : x + L - rim - 0.5;
  difference() {
    union() {
      translate([x, -D/2, H]) cube([L, D, cover_t]);
      // бортик внутрь стенок
      for (y = [-D/2 + wall + 0.4, D/2 - wall - 2.4]) translate([a, y, H - 5]) cube([b - a, 2, 5 + e]);
      if (i != 2) translate([i == 1 ? a : b - 2, -D/2 + wall + 0.4, H - 5]) cube([2, D - 2*wall - 0.8, 5 + e]);
      // рёбра стыков
      for (fx = concat(i > 1 ? [x] : [], i < 3 ? [x + L - 4] : []), y = [-97, 89]) translate([fx, y, H - 10]) cube([4, 8, 10 + e]);
    }
    for (px = concat(i > 1 ? [x] : [], i < 3 ? [x + L] : []), y = [-93, 93])
      translate([px - 6, y, H - 5]) rotate([0, 90, 0]) cylinder(d = 3.4, h = 12);
    translate([win_x[0], -win_y, H - 1]) cube([win_x[1] - win_x[0], 2*win_y, cover_t + 2]);   // окно
    for (hx = hinge_x, dx = [-5, 5]) translate([hx + dx, D/2 - 10, H - 1]) cylinder(d = 3.4, h = cover_t + 2);
  }
}

// Петля из двух половин, ось - болт M3x45. Начало: x - середина, y - стенка, z - верх стенки.
module knuckle(x0, w) { translate([x0, 4, 0]) rotate([0, 90, 0]) cylinder(d = 8, h = w); }
module pin_hole() { translate([-25, 4, 0]) rotate([0, 90, 0]) cylinder(d = 3.4, h = 50); }

module hinge_wall() {
  difference() {
    union() {
      translate([-20, 0, -22]) cube([40, 3, 18]);
      for (x0 = [-20, 10]) hull() { knuckle(x0, 10); translate([x0, 0, -12]) cube([10, 3, 8]); }
    }
    pin_hole();
    for (dx = [-15, 15]) translate([dx, -1, -17]) ycyl(3.4, 8);
  }
}

module hinge_cover() {   // хвостик за осью - упор примерно на 105 градусах
  difference() {
    union() {
      translate([-9.7, -16, cover_t]) cube([19.4, 34, 3]);
      hull() { knuckle(-9.7, 19.4); translate([-9.7, 0.3, cover_t]) cube([19.4, 7.4, 3]); }
    }
    pin_hole();
    for (dx = [-5, 5]) translate([dx, -10, cover_t - 1]) cylinder(d = 3.4, h = 6);
  }
}

module cover_opened() {
  translate([0, axis_y, H]) rotate([-open_deg, 0, 0]) translate([0, -axis_y, -H]) children();
}

notch_d = 35;      // ширина выреза на левой короткой стороне стекла, считаем что по центру
notch_depth = 24;  // глубина: 314 - 290; прямой участок + полукруг на конце
glass_t = 2;       // толщина стекла
module notch_2d(gap) {   // gap - зазор для заглушки
  straight = notch_depth - notch_d/2;
  translate([0, -notch_d/2 + gap]) square([straight, notch_d - 2*gap]);
  translate([straight, 0]) intersection() { circle(d = notch_d - 2*gap); translate([0, -notch_d/2]) square(notch_d); }
}
module glass_plug() { linear_extrude(glass_t) notch_2d(0.2); }
module glass_sheet() {
  translate([con_x - glass[0]/2, D/2 - glass[1], H + cover_t]) difference() {
    cube([glass[0], glass[1], glass_t]);
    translate([0, glass[1]/2, -1]) linear_extrude(glass_t + 2) notch_2d(0);
  }
}

module joy_clamp() {   // прижимает плату джойстика сзади
  difference() {
    translate([-5, -22, 0]) cube([10, 44, 3]);
    for (y = [-17.5, 17.5]) translate([0, y, -1]) cylinder(d = 3.4, h = 5);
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
  group("deck") for (i = [1:3]) deck(i);
  group("walls") {
    for (i = [1:3]) spool_wall(i);
    for (hx = hinge_x) translate([hx, D/2, H]) hinge_wall();
  }
  group("cover") cover_opened() {
    for (i = [1:3]) cover(i);
    for (hx = hinge_x) translate([hx, D/2, H]) hinge_cover();
  }
  group("console") console();
  group("glass") cover_opened() glass_sheet();
  group("cover") cover_opened() translate([con_x - glass[0]/2, D/2 - glass[1]/2, H + cover_t]) glass_plug();
  group("towers") { at_servo() servo_post(); at_sensor() sensor_post(); }
  group("rotor") {
    for (x = [0, src_x]) translate([x, 0, 1.5]) turntable();
    translate([pivot[0] - 10, pivot[1], gz]) rotate([0, 0, -90]) rotate([90, 0, 0]) arm();
  }
}

// панель пульта кладётся лицом на стол
module on_print() {
  rotate([180, 0, 0]) rotate([tilt - 90, 0, 0]) translate([-con_x, D/2 + con_d + con_out/2, -con_top + con_h/2]) children();
}
if (part == "assembly") assembly();
// всё развёрнуто для печати
for (i = [1:3]) {
  if (part == str("tray", i)) translate([-x_of(i) - L/2, 0, -bottom]) tray(i);
  if (part == str("deck", i)) translate([x_of(i) + L/2, 0, 0]) rotate([0, 180, 0]) deck(i);
  if (part == str("wall", i)) translate([-x_of(i) - L/2, 0, 0]) spool_wall(i);
  if (part == str("cover", i)) translate([x_of(i) + L/2, 0, H + cover_t]) rotate([0, 180, 0]) cover(i);
}
if (part == "hinge_wall") translate([0, 0, 20]) rotate([0, 90, 0]) hinge_wall();
if (part == "hinge_cover") translate([0, 0, 9.7]) rotate([0, 90, 0]) hinge_cover();
if (part == "console") on_print() console();
if (part == "joy_clamp") joy_clamp();
if (part == "glass_plug") glass_plug();
if (part == "motor_mount") translate([0, 0, 68]) motor_mount();
if (part == "servo_post") servo_post();
if (part == "sensor_post") sensor_post();
if (part == "turntable") turntable();
if (part == "coupler") coupler();
if (part == "sleeve") sleeve();
if (part == "spacer") spacer();
if (part == "arm") translate([0, 0, 5]) mirror([0, 0, 1]) arm();

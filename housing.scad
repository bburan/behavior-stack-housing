// Stacking snap-together housing: base (power box) + one stacker per further box + cap.
// The power box is always at the bottom. A stacker sits on the box below it: its lower edge clamps that box and has
// that box's jack openings; its upper edge holds the next box. The cap closes the top box.
// z = 0 is the joint just above each board. All parts print without supports.
include <boards.scad>
part = "stack";        // base | stacker | cap | stack | exploded | check_* | hold_*
below = "power";       // stacker, cap: the box under the part
above = "strobe";      // stacker: the box on top of the part
boxes = ["power", "strobe"];   // "stack" and "exploded": the boxes from the bottom up

pitch = 15.6;          // board-to-board pitch: MEASURE on a real stack before printing a stacker
pcb = 1.6;
gap = 0.4;             // board edge to wall
wall = 2.4;
lip = 1.0;             // how far ledges and tabs reach over the board edge
play = 0.1;            // vertical play of the board
tail = 6.0;            // space below the power box for its pins: 3.2 mm header, 4 mm jack, 4.5 mm converter (MEASURE)
floor_t = 1.8;
cap_in = 13; roof = 2;
t = gap + wall;        // board edge to outer face
// snap arms: kept clear of every jack on the left wall (power box jack at 11-23, strobe jacks at 23-47)
arm_w = 8; arm_t = 1.0; arm_h = 12; hook = 0.7; hook_z = 9.9; fit = 0.15;
arms_at = [["left", H - 7], ["left", 5], ["right", H - 7], ["right", H - 48]];
$fn = 48; e = 0.01;

function bd(name) = boards[search([name], boards)[0]];
function jacks(name) = bd(name)[5];
function tall(name) = bd(name)[6];

// Local frame on a wall: x to the viewer's right, -y outward, y = 0 at the board edge.
module on(side, pos) {
  if (side == "front") translate([pos, 0, 0]) children();
  if (side == "rear")  translate([pos, H, 0]) rotate(180) children();
  if (side == "left")  translate([0, pos, 0]) rotate(-90) children();
  if (side == "right") translate([W, pos, 0]) rotate(90) children();
}
module box(x0, x1, y0, y1, z0, z1) translate([x0, y0, z0]) cube([x1 - x0, y1 - y0, z1 - z0]);
module outline(d) translate([-d, -d]) square([W + 2*d, H + 2*d]);
module outer(z0, z1) translate([0, 0, z0]) linear_extrude(z1 - z0) offset(r = t) square([W, H]);
module inner(z0, z1) translate([0, 0, z0]) linear_extrude(z1 - z0) outline(gap);
module frustum(z0, d0, z1, d1) hull() {
  translate([0, 0, z0]) linear_extrude(e) outline(d0);
  translate([0, 0, z1 - e]) linear_extrude(e) outline(d1);
}
module shell(z0, z1) difference() { outer(z0, z1); inner(z0 - e, z1 + e); }

// ---- features at the top of a lower part (base, stacker): board pocket and snap arms ----
module ledge() let (top = -pcb - play, s = gap + lip) difference() {
  inner(top - 0.8 - s, top);
  translate([0, 0, top - 1]) linear_extrude(2) outline(-lip);
  frustum(top - 0.8 - s - e, gap, top - 0.8 + e, -lip);
}
module arms() for (a = arms_at) on(a[0], a[1])
  translate([-arm_w/2, 0, 0]) rotate([90, 0, 90]) linear_extrude(arm_w)
    polygon([[-t, -1], [-t, arm_h], [-t + arm_t, arm_h], [-t + arm_t + hook, hook_z + 1.2], [-t + arm_t + hook, hook_z + 0.6],
             [-t + arm_t, hook_z], [-t + arm_t, -1]]);
module lower_cuts(b) for (j = jacks(b)) on(j[1], j[2]) {
  if (j[0] != "power") box(-3, 3, -t - 1, 1 - lip, -0.4, 1);          // room under the jack nose
  if (j[0] == "strobe") counterbore();
}

// ---- features at the bottom of an upper part (stacker, cap): jack openings, hold-down tabs, hook windows ----
module counterbore() translate([0, -t + 1, 2.5]) rotate([90, 0, 0]) cylinder(d = 10.5, h = 5);
module tabs(b) let (s = gap + lip) difference() {
  inner(0, 1.2 + s);
  translate([0, 0, -1]) linear_extrude(2.2 + e) outline(-lip);
  frustum(1.2, -lip, 1.2 + s + e, gap);
  for (j = jacks(b)) on(j[1], j[2]) let (w = j[0] == "power" ? 6.2 : 5.2) box(-w, w, -t, 3, -1, 9);
  for (p = tall(b)) box(p[0] - 0.5, p[1] + 0.5, p[2] - 0.5, p[3] + 0.5, -1, 9);
  let (y = bd(b)[3][1]) box(W - 8, W + 5, y - 19*2.54 - 2, y + 2, -1, 9);
}
module upper_cuts(b) {
  for (j = jacks(b)) if (j[5]) on(j[1], j[2]) {
    if (j[0] == "power") box(-5.9, 5.9, -t - 1, e, -1, 12.6);
    else { box(-3, 3, -t - 1, e, -1, 2.5); translate([0, e, 2.5]) rotate([90, 0, 0]) cylinder(r = 3, h = t + 1); }
    if (j[0] == "strobe") counterbore();
  }
  for (a = arms_at) on(a[0], a[1]) {
    box(-arm_w/2 - 0.3, arm_w/2 + 0.3, -t - 1, -t + arm_t + fit, -1, arm_h + 0.3);
    box(-arm_w/2 - 0.3, arm_w/2 + 0.3, -t - 1, -t + arm_t + fit, arm_h, arm_h + 1.8);   // fingernail slot
    box(-arm_w/2 - 0.3, arm_w/2 + 0.3, -t, 1 - lip + e, hook_z, arm_h);
  }
}
module words(s, size) text(s, size = size, font = "Arial:style=Bold", halign = "center", valign = "center", $fn = 12);
function size(j) = len(j[3]) > 5 || j[0] == "power" ? 2 : 2.5;
module wall_labels(b) for (j = jacks(b)) if (j[5]) on(j[1], j[2])
  translate([0, -t + 0.4, j[0] == "power" ? 14 : 9.6]) rotate([90, 0, 0]) linear_extrude(1) words(j[3], size(j));

// ---- parts ----
module base() let (bottom = -pcb - play - tail) {
  difference() {
    union() { shell(bottom, 0); outer(bottom - floor_t, bottom); ledge(); }
    lower_cuts("power");
  }
  arms();
}
module stacker(b = below, a = above) {
  difference() {
    union() { shell(0, pitch); tabs(b); translate([0, 0, pitch]) ledge(); }
    upper_cuts(b); wall_labels(b);
    translate([0, 0, pitch]) lower_cuts(a);
  }
  translate([0, 0, pitch]) arms();
}
module cap(b = below) difference() {
  union() { shell(0, cap_in + e); outer(cap_in, cap_in + roof); tabs(b); }
  upper_cuts(b); wall_labels(b);
  // labels on the lid, next to each jack
  translate([0, 0, cap_in + roof - 0.5]) linear_extrude(1) {
    for (j = jacks(b)) if (j[5]) on(j[1], j[2]) translate([0, 3]) rotate(j[1] == "rear" ? 180 : 0)
      words(j[3], len(j[3]) > 8 ? 1.8 : size(j));
    translate([W/2, H/2 + 3]) words(bd(b)[1], 7);
    translate([W/2, H/2 - 7]) words(bd(b)[2], 3.5);
  }
}

// ---- simple solid model of an assembled board, from the manufacturers' drawings ----
module board(b) translate([0, 0, -play]) {
  difference() { box(0, W, 0, H, -pcb, 0); for (h = bd(b)[4]) translate([h[0], h[1], -5]) cylinder(d = 3.2, h = 10); }
  for (j = jacks(b)) on(j[1], j[2]) {
    if (j[0] == "power") { box(-4.5, 4.5, 0, 13.8, 0, 10.9); box(-4.7, 4.7, 7, 14, -4, 0); }
    else {
      box(-3, 3, 0, j[0] == "audio" ? 11.1 : 14.5, 0, 5); box(-5, 5, 1.3, 11, 0, 0.6);
      translate([0, e, 2.5]) rotate([90, 0, 0]) cylinder(d = 5, h = j[0] == "audio" ? 3 : 2.5);
    }
  }
  for (p = tall(b)) { box(p[0], p[1], p[2], p[3], 0, p[5]); if (p[4] < 0) box(p[0] + 2, p[1] - 2, p[2] + 2, p[3] - 2, p[4] - pcb, -pcb); }
  let (h = bd(b)[3], x = h[0], y = h[1]) {
    box(x - 1.27 - 2.6, x - 1.27 + 2.6, y - 19*2.54 - 1.5, y + 1.5, 0, h[3]);
    for (i = [0:19], k = [0, 1]) box(x - k*2.54 - 0.35, x - k*2.54 + 0.35, y - i*2.54 - 0.35, y - i*2.54 + 0.35, -pcb - h[2], 0);
  }
}

module stack(open = 0) {
  color("SteelBlue") base();
  for (i = [0:len(boxes) - 1]) translate([0, 0, i*pitch + (2*i + 0.6)*open]) {
    color("DarkGreen") board(boxes[i]);
    if (i < len(boxes) - 1) translate([0, 0, 0.8*open]) color("Goldenrod") stacker(boxes[i], boxes[i + 1]);
    else translate([0, 0, 0.9*open]) color("LightSteelBlue") cap(boxes[i]);
  }
}
if (part == "base") base();
if (part == "stacker") stacker();
if (part == "cap") translate([0, H, cap_in + roof]) rotate([180, 0, 0]) cap();     // lid down
if (part == "stack") stack();
if (part == "exploded") stack(28);

// ---- checks used by build.py: each must come out empty ----
module lift(zs) for (z = zs) translate([0, 0, z]) children();
module next() translate([0, 0, pitch]) children();
steps = [0.5 : 1.5 : 20];
if (part == "check_board_base") intersection() { base(); lift([0, each steps]) board("power"); }
if (part == "check_board_stacker") intersection() { stacker(); union() { board(below); next() lift([0, each steps]) board(above); } }
if (part == "check_board_cap") intersection() { board(below); lift([0, each steps]) cap(); }
if (part == "check_stacker_on") intersection() { board(below); lift([0, each steps]) stacker(); }
// (the pins of the box above go into the socket of the box below: that is the one place they may meet)
if (part == "check_boards") difference() {
  intersection() { board(below); next() board(above); }
  let (h = bd(below)[3]) box(h[0] - 1.27 - 2.6, h[0] - 1.27 + 2.6, h[1] - 19*2.54 - 1.5, h[1] + 1.5, -1, h[3]);
}
if (part == "check_base_stacker") intersection() { base(); lift([0.02]) stacker(); }
if (part == "check_base_cap") intersection() { base(); lift([0.02]) cap(); }
if (part == "check_stacker_cap") intersection() { stacker(); lift([0.02]) next() cap(above); }
// must NOT be empty: lifting a part 1 mm without releasing the arms has to be blocked by the hooks
if (part == "hold_stacker") intersection() { base(); lift([1]) stacker(); }
if (part == "hold_cap") intersection() { stacker(); lift([1]) next() cap(above); }
if (part == "hold_board") intersection() { board(below); translate([0, 0, -0.3]) cap(); }

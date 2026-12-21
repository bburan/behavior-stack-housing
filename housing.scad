// Stacking snap-together housing: base + (stacker per extra board) + cap.
// z = 0 is the joint just above each board. All parts print without supports.
include <board.scad>
part = "stack";        // base | stacker | cap | stack | exploded | check_*
n = 2;                 // boards shown in "stack" and "exploded"

pitch = 15.6;          // board-to-board pitch: MEASURE on a real stack before printing the stacker
pcb = 1.6;
gap = 0.4;             // board edge to wall
wall = 2.4;
lip = 1.0;             // how far ledges and tabs reach over the board edge
play = 0.1;            // vertical play of the board
tail = 12.1;           // space below the bottom board for the 10.9 mm header tails
floor_t = 1.8;
cap_in = 13; roof = 2;
t = gap + wall;        // board edge to outer face
// snap arms
arm_w = 9; arm_t = 1.0; arm_h = 12; hook = 0.7; hook_z = 9.9; fit = 0.15;
arm_y = [H - 7, H - 48];   // same on the left and right walls
$fn = 48; e = 0.01;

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
module arms() for (side = ["left", "right"], y = arm_y) on(side, y)
  translate([-arm_w/2, 0, 0]) rotate([90, 0, 90]) linear_extrude(arm_w)
    polygon([[-t, -1], [-t, arm_h], [-t + arm_t, arm_h], [-t + arm_t + hook, hook_z + 1.2], [-t + arm_t + hook, hook_z + 0.6],
             [-t + arm_t, hook_z], [-t + arm_t, -1]]);
module lower_cuts() for (j = jacks) on(j[1], j[2]) {
  if (j[0] != "power") box(-3, 3, -t - 1, 1 - lip, -0.4, 1);          // room under the jack nose
  if (j[0] == "strobe") counterbore();
}

// ---- features at the bottom of an upper part (stacker, cap): jack openings, hold-down tabs, hook windows ----
module counterbore() translate([0, -t + 1, 2.5]) rotate([90, 0, 0]) cylinder(d = 10.5, h = 5);
module tabs() let (s = gap + lip) difference() {
  inner(0, 1.2 + s);
  translate([0, 0, -1]) linear_extrude(2.2 + e) outline(-lip);
  frustum(1.2, -lip, 1.2 + s + e, gap);
  for (j = jacks) on(j[1], j[2]) let (w = j[0] == "power" ? 6.2 : 5.2) box(-w, w, -t, 3, -1, 9);
  box(W - 8, W + 5, header_pin1[1] - 19*2.54 - 2, header_pin1[1] + 2, -1, 9);
}
module upper_cuts() {
  for (j = jacks) on(j[1], j[2]) {
    if (j[0] == "power") box(-5.9, 5.9, -t - 1, e, -1, 12.6);
    else { box(-3, 3, -t - 1, e, -1, 2.5); translate([0, e, 2.5]) rotate([90, 0, 0]) cylinder(r = 3, h = t + 1); }
    if (j[0] == "strobe") counterbore();
  }
  for (side = ["left", "right"], y = arm_y) on(side, y) {
    box(-arm_w/2 - 0.3, arm_w/2 + 0.3, -t - 1, -t + arm_t + fit, -1, arm_h + 0.3);
    box(-arm_w/2 - 0.3, arm_w/2 + 0.3, -t - 1, -t + arm_t + fit, arm_h, arm_h + 1.8);   // fingernail slot
    box(-arm_w/2 - 0.3, arm_w/2 + 0.3, -t, 1 - lip + e, hook_z, arm_h);
  }
}
function label(j) = j[0] == "power" ? "5V DC" : j[3] == "STROBE OUT" ? "STB OUT" : j[3][0] == "S" && j[3][1] == "E" ? str("SEN ", j[3][7]) : j[3];
module words(s, size) text(s, size = size, font = "Arial:style=Bold", halign = "center", valign = "center", $fn = 12);
module wall_labels() for (j = jacks) on(j[1], j[2])
  translate([0, -t + 0.4, j[0] == "power" ? 14 : 9.6]) rotate([90, 0, 0]) linear_extrude(1)
    words(label(j), len(label(j)) > 5 || j[0] == "power" ? 2 : 2.5);

// ---- parts ----
module base() let (bottom = -pcb - play - tail) {
  difference() {
    union() { shell(bottom, 0); outer(bottom - floor_t, bottom); ledge(); }
    lower_cuts();
  }
  arms();
}
module stacker() {
  difference() {
    union() { shell(0, pitch); tabs(); translate([0, 0, pitch]) ledge(); }
    upper_cuts(); wall_labels();
    translate([0, 0, pitch]) lower_cuts();
  }
  translate([0, 0, pitch]) arms();
}
module cap() difference() {
  union() { shell(0, cap_in + e); outer(cap_in, cap_in + roof); tabs(); }
  upper_cuts(); wall_labels();
  // labels on the lid, next to each jack
  translate([0, 0, cap_in + roof - 0.5]) linear_extrude(1) {
    for (j = jacks) on(j[1], j[2]) translate([0, 3]) rotate(j[1] == "rear" ? 180 : 0)
      words(label(j), len(label(j)) > 8 ? 1.8 : len(label(j)) > 5 || j[0] == "power" ? 2 : 2.5);
    translate([W/2, H/2 + 3]) words("IR STROBE", 7);
    translate([W/2, H/2 - 7]) words("5 V only, centre +", 3.5);
  }
}

// ---- simple solid model of the assembled board, from the manufacturers' drawings ----
module board() translate([0, 0, -play]) {
  difference() { box(0, W, 0, H, -pcb, 0); for (h = holes) translate([h[0], h[1], -5]) cylinder(d = 3.2, h = 10); }
  for (j = jacks) on(j[1], j[2]) {
    if (j[0] == "power") { box(-4.5, 4.5, 0, 13.8, 0, 10.9); box(-4.7, 4.7, 7, 14, -4, 0); }
    else {
      box(-3, 3, 0, j[0] == "audio" ? 11.1 : 14.5, 0, 5); box(-5, 5, 1.3, 11, 0, 0.6);
      translate([0, e, 2.5]) rotate([90, 0, 0]) cylinder(d = 5, h = j[0] == "audio" ? 3 : 2.5);
    }
  }
  let (x = header_pin1[0], y = header_pin1[1]) {
    box(x - 1.27 - 2.6, x - 1.27 + 2.6, y - 19*2.54 - 1.5, y + 1.5, 0, 11.2);
    for (i = [0:19], k = [0, 1]) box(x - k*2.54 - 0.35, x - k*2.54 + 0.35, y - i*2.54 - 0.35, y - i*2.54 + 0.35, -pcb - 11.1, 0);
  }
}

module stack(open = 0) {
  color("SteelBlue") base();
  for (i = [0:n - 1]) translate([0, 0, i*pitch + (2*i + 0.6)*open]) {
    color("DarkGreen") board();
    if (i < n - 1) translate([0, 0, 0.8*open]) color("Goldenrod") stacker();
    else translate([0, 0, 0.9*open]) color("LightSteelBlue") cap();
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
if (part == "check_board_base") intersection() { base(); lift([0, each steps]) board(); }
if (part == "check_board_stacker") intersection() { stacker(); union() { board(); next() lift([0, each steps]) board(); } }
if (part == "check_board_cap") intersection() { board(); lift([0, each steps]) cap(); }
if (part == "check_stacker_on") intersection() { board(); lift([0, each steps]) stacker(); }
if (part == "check_base_stacker") intersection() { base(); lift([0.02]) stacker(); }
if (part == "check_base_cap") intersection() { base(); lift([0.02]) cap(); }
if (part == "check_stacker_cap") intersection() { stacker(); lift([0.02]) next() cap(); }
// must NOT be empty: lifting a part 1 mm without releasing the arms has to be blocked by the hooks
if (part == "hold_stacker") intersection() { base(); lift([1]) stacker(); }
if (part == "hold_cap") intersection() { stacker(); lift([1]) next() cap(); }
if (part == "hold_board") intersection() { board(); translate([0, 0, -0.3]) cap(); }

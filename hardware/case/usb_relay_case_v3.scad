// ============================================================
// v3: 4 corner screws into heat-set inserts (or self-tapping), tongue/groove kept
// Snap-together protective case for the NOYITO 1-channel
// HID USB relay stick (ASIN B0B537CDBZ, part NOHID1248CH)
//
// Two parts: TRAY (bottom) + LID (top). The USB-A plug sticks
// out of the front, the terminal-block wire entries are open at
// the rear, and screwdriver tubes in the lid give insulated
// access to the 3 terminal screws.
//
// MEASURE YOUR BOARD and adjust the values marked  <-- CHECK
// Render a part:  part = "tray" | "lid" | "assembly" | "print"
// ============================================================

part = "print";

/* ---------- Board (all mm) ---------- */
pcb_l   = 49.0;   // PCB length, front edge (plug) to rear edge   <-- CHECK
pcb_w   = 16.5;   // PCB width                                    <-- CHECK
pcb_t   = 1.6;    // PCB thickness
under_h = 2.5;    // clearance under PCB for solder joints / pins <-- CHECK
top_h   = 15.3;   // tallest part above PCB (Songle relay ~15.3)  <-- CHECK

/* ---------- USB-A plug (standard male) ---------- */
plug_w     = 12.0;  // USB-A shell width (spec 12.0)
plug_h     = 4.5;   // USB-A shell height (spec 4.5)
plug_z     = 0.0;   // plug bottom relative to PCB TOP surface.
                    // 0 = plug sits on top of PCB;
                    // -(plug_h-pcb_t)/2 = PCB runs through plug middle <-- CHECK
plug_y     = 0.0;   // plug centre offset across width
plug_clr   = 0.35;  // clearance around plug shell

/* ---------- Screw terminal (KF301-3P style) ---------- */
term_n      = 3;     // positions (NO / COM / NC)
term_pitch  = 5.0;   // screw pitch                                <-- CHECK
term_y0     = 0.0;   // offset of the middle screw across width
term_screw_x = 3.75; // screw centre distance from PCB REAR edge   <-- CHECK
term_h      = 10.0;  // terminal block top above PCB top           <-- CHECK
screw_hole  = 3.6;   // screwdriver access hole dia
wire_slot_w = pcb_w + 2*0.4; // rear opening width for wires (full inner width)
wire_slot_h = 8.0;   // rear opening height above PCB top          <-- CHECK

/* ---------- Optional LED windows (PCB coords: [x from front edge, y from centre]) ---------- */
led_holes = [];      // e.g. [[20, -5], [24, -5]]
led_d     = 2.2;

/* ---------- Enclosure ---------- */
clr    = 0.4;   // gap between board and inner walls
wall   = 2.0;   // side wall
floor_t = 1.2;  // bottom thickness
roof_t  = 1.2;  // top thickness
corner_r = 2.0;
lip_h   = 3.5;  // overlap height of the tongue-and-groove joint (v2: deeper)
lip_t   = 1.0;  // tongue thickness (inner half of wall)
fit     = 0.12; // sliding clearance in the joint (v2: tighter)
bump    = 0;    // old v1 friction bumps (replaced by latches)


/* ---------- v3 fasteners ---------- */
// "m3_heatset" | "m2_5_heatset" | "m2_heatset" | "m3_selftap" | "m2_selftap"
fastener = "m3_heatset";
//                 hole in lid, hole depth, clearance, head dia, head height
F = fastener == "m3_heatset"   ? [4.0, 7.0, 3.4, 5.5, 3.0] :
    fastener == "m2_5_heatset" ? [3.6, 6.0, 2.9, 4.5, 2.5] :
    fastener == "m2_heatset"   ? [3.2, 5.0, 2.4, 3.8, 2.0] :
    fastener == "m3_selftap"   ? [2.5, 9.0, 3.4, 5.5, 3.0] :
                                 [1.6, 8.0, 2.4, 3.8, 2.0];   // m2_selftap
ins_d     = F[0];   // insert / pilot hole diameter in the lid
ins_depth = F[1];   // insert / pilot hole depth
clr_d     = F[2];   // screw clearance hole in the tray
head_d    = F[3] + 0.6;  // counterbore diameter
head_h    = F[4] + 0.3;  // counterbore depth (screw head sits flush/recessed)
boss_wall = 1.8;    // plastic around the insert
boss_od   = ins_d + 2 * boss_wall;
screw_on  = true;

/* ---------- v2 snap latches (2 per long side) ---------- */
latch_on   = false;  // v2 snap latches (off in v3)
latch_xf   = [0.27, 0.73]; // positions along the length (fraction)
latch_w    = 7.0;   // finger width
latch_t    = 1.2;   // finger thickness
latch_len  = 9.0;   // free length of finger above the split line
latch_drop = 3.6;   // how far the finger reaches down over the tray
latch_slot = 0.8;   // slot cut either side of the finger
latch_clr  = 0.25;  // side clearance in the tray pocket
hook       = 0.7;   // hook depth (more = stronger hold, harder to open)
hook_ramp  = 0.9;   // lead-in ramp height
hook_flat  = 0.5;   // flat portion above the ramp
ledge   = 1.0;  // PCB support ledge width along the long sides

$fn = 48;

/* ---------- Derived ---------- */
cav_x0 = -clr;               cav_x1 = pcb_l + clr;
cav_y  = pcb_w/2 + clr;
cav_z0 = -under_h;           cav_z1 = pcb_t + top_h + 0.4;
out_x0 = cav_x0 - wall;      out_x1 = cav_x1 + wall;
out_y  = cav_y + wall;
out_z0 = cav_z0 - floor_t;   out_z1 = cav_z1 + roof_t;
split_z = pcb_t;             // parts separate at PCB top surface
pcb_top = pcb_t;
BIG = 200;

module rbox(x0, x1, y, z0, z1, r) {
    hull() for (x = [x0 + r, x1 - r], s = [-1, 1])
        translate([x, s * (y - r), z0]) cylinder(r = r, h = z1 - z0);
}

// v3 screw positions: near the 4 corners, outside the board cavity
boss_yc = cav_y + wall + ins_d/2 - 1.2;          // keeps >=0.8 mm between hole and cavity
boss_xs = [out_x0 + boss_od/2 + 0.5, out_x1 - boss_od/2 - 0.5];
module boss_pts() { for (s = [-1, 1], x = boss_xs) translate([x, s * boss_yc, 0]) children(); }
module lobes() {
    if (screw_on) for (s = [-1, 1], x = boss_xs) hull() {
        translate([x, s * boss_yc, out_z0]) cylinder(d = boss_od, h = out_z1 - out_z0, $fn = 64);
        x0 = max(out_x0 + corner_r, x - boss_od/2 - 2.5);
        x1 = min(out_x1 - corner_r, x + boss_od/2 + 2.5);
        translate([x0, s > 0 ? out_y - 1 : -out_y, out_z0])
            cube([x1 - x0, 1, out_z1 - out_z0]);
    }
}
module outer()  { rbox(out_x0, out_x1, out_y, out_z0, out_z1, corner_r); lobes(); }
module cavity() rbox(cav_x0, cav_x1, cav_y, cav_z0, cav_z1, 0.5);

// shell = outer minus cavity, with PCB ledges added
module shell() {
    difference() {
        outer();
        cavity();
    }
    // ledges the PCB rests on
    for (s = [-1, 1])
        translate([cav_x0, s > 0 ? cav_y - (clr + ledge) : -cav_y, cav_z0 - 0.01])
            cube([cav_x1 - cav_x0, clr + ledge, under_h + 0.01]);
}

// openings shared by both parts
module cutouts() {
    // USB plug opening through the front wall
    translate([out_x0 - 1, plug_y - plug_w/2 - plug_clr, pcb_top + plug_z - plug_clr])
        cube([wall + 2, plug_w + 2*plug_clr, plug_h + 2*plug_clr]);
    // wire entry opening at rear (starts at split so it prints cleanly)
    translate([cav_x1 - 1, term_y0 - wire_slot_w/2, split_z - 0.01])
        cube([wall + 2, wire_slot_w, wire_slot_h - split_z + pcb_top]);
    // screwdriver holes
    for (i = [0 : term_n - 1])
        translate([pcb_l - term_screw_x, term_y0 + (i - (term_n-1)/2) * term_pitch, pcb_top + term_h + 0.5])
            cylinder(d = screw_hole, h = BIG);
    // LED windows
    for (p = led_holes)
        translate([p[0], p[1], 0]) cylinder(d = led_d, h = BIG);
}

// insulating screwdriver tubes hanging from the roof
module screw_tubes() {
    difference() {
        hull() for (i = [0, term_n - 1])
            translate([pcb_l - term_screw_x, term_y0 + (i - (term_n-1)/2) * term_pitch, pcb_top + term_h + 0.8])
                cylinder(d = screw_hole + 1.8, h = cav_z1 - (pcb_top + term_h + 0.8) + 0.01);
    }
}

// tongue (on tray) – inner part of the wall, extending above split
module tongue(extra = 0) {
    difference() {
        rbox(out_x0 + wall - lip_t - extra, out_x1 - wall + lip_t + extra,
             out_y - wall + lip_t + extra, split_z - 0.01, split_z + lip_h + extra, 1.0);
        cavity();
    }
}

module bumps(grow = 0) {
    if (bump > 0)
        for (s = [-1, 1], fx = [0.25, 0.75])
            translate([out_x0 + fx * (out_x1 - out_x0), s * (out_y - wall + lip_t), split_z + lip_h/2])
                scale([3, 1, 1]) sphere(r = bump + grow, $fn = 24);
}

/* ---------- v2 latch geometry (built for +y side, mirrored for -y) ---------- */
function latch_xc(f) = out_x0 + f * (out_x1 - out_x0);
latch_zb = split_z - latch_drop;          // finger tip
hook_top = latch_zb + hook_ramp + hook_flat;

module side_mirror() { children(); mirror([0, 1, 0]) children(); }

// finger + hook (added to lid)
module latch_fingers() {
    if (latch_on) side_mirror() for (f = latch_xf) {
        xc = latch_xc(f);
        translate([xc - latch_w/2, out_y - latch_t, latch_zb])
            cube([latch_w, latch_t, latch_drop + latch_len + 0.01]);
        // hook: ramp at bottom, flat catch at top
        translate([xc - latch_w/2, out_y - latch_t, latch_zb])
            rotate([90, 0, 90]) linear_extrude(latch_w)
                polygon([[0, 0], [-hook, hook_ramp], [-hook, hook_ramp + hook_flat], [0, hook_ramp + hook_flat]]);
    }
}

// slots + inner relief around each finger (cut from lid)
module latch_lid_cuts() {
    if (latch_on) side_mirror() for (f = latch_xf) {
        xc = latch_xc(f);
        // two slots through the wall
        for (sx = [-1, 1])
            translate([xc + sx * (latch_w/2 + latch_slot/2) - latch_slot/2, out_y - wall - 0.5, split_z - 0.01])
                cube([latch_slot, wall + 1, latch_len + 0.01]);
        // remove the wall material behind the finger so it can flex
        translate([xc - latch_w/2 - 0.01, out_y - wall - 0.5, split_z - 0.01])
            cube([latch_w + 0.02, wall + 0.5 - latch_t + 0.01, latch_len + 0.01]);
    }
}

// pocket + catch notch (cut from tray), also clears the tongue at the finger
module latch_tray_cuts() {
    if (latch_on) side_mirror() for (f = latch_xf) {
        xc = latch_xc(f);
        pw = latch_w + 2 * latch_clr;
        // pocket the finger sits in, flush with the outside
        translate([xc - pw/2, out_y - latch_t - 0.15, latch_zb - 0.15])
            cube([pw, latch_t + 1, latch_drop + lip_h + 1]);
        // catch notch for the hook
        translate([xc - pw/2, out_y - latch_t - hook - 0.25, latch_zb - 0.15])
            cube([pw, hook + latch_t + 1, hook_top - latch_zb + 0.25]);
        // tongue removed across finger + slots
        translate([xc - latch_w/2 - latch_slot - 0.2, out_y - wall - 0.5, split_z])
            cube([latch_w + 2 * latch_slot + 0.4, wall + 1, lip_h + 1]);
    }
}

module boss_keepout() {
    if (screw_on) boss_pts() translate([0, 0, out_z0 - 1]) cylinder(d = boss_od + 0.6, h = out_z1 - out_z0 + 2);
}

module screw_tray_cuts() {
    if (screw_on) boss_pts() {
        translate([0, 0, out_z0 - 1]) cylinder(d = clr_d, h = split_z - out_z0 + 2, $fn = 32);
        translate([0, 0, out_z0 - 1]) cylinder(d = head_d, h = head_h + 1, $fn = 48);
    }
}
module screw_lid_cuts() {
    if (screw_on) boss_pts() {
        translate([0, 0, split_z - 0.01]) cylinder(d = ins_d, h = ins_depth, $fn = 32);
        // small lead-in chamfer so the insert/screw starts straight
        translate([0, 0, split_z - 0.01]) cylinder(d1 = ins_d + 0.8, d2 = ins_d, h = 0.4, $fn = 32);
    }
}

module tray() {
    difference() {
        union() {
            intersection() {
                shell();
                translate([-BIG/2, -BIG/2, -BIG]) cube([BIG, BIG, BIG + split_z]);
            }
            difference() { tongue(); boss_keepout(); }
            bumps();
        }
        cutouts();
        latch_tray_cuts();
        screw_tray_cuts();
    }
}

module lid() {
    difference() {
        union() {
            intersection() {
                shell();
                translate([-BIG/2, -BIG/2, split_z]) cube([BIG, BIG, BIG]);
            }
            screw_tubes();
        }
        difference() { tongue(fit); boss_keepout(); }  // groove for the tongue (solid at bosses)
        bumps(0.1);            // snap detents
        cutouts();
        latch_lid_cuts();
        screw_lid_cuts();
    }
    latch_fingers();
}

module board_ghost() {
    %translate([0, -pcb_w/2, 0]) cube([pcb_l, pcb_w, pcb_t]);
    %translate([-12, plug_y - plug_w/2, pcb_top + plug_z]) cube([12 + 4, plug_w, plug_h]);
    %translate([18, -7.75, pcb_top]) cube([19, 15.5, top_h]);
    %translate([pcb_l - 7.5, -7.5, pcb_top]) cube([7.5, 15, term_h]);
}

if (part == "tray") translate([0,0,-out_z0]) tray();  // sitting on the bed
else if (part == "lid") translate([0,0,out_z1]) rotate([180,0,0]) lid();  // roof-down for printing
else if (part == "lid_assembled") lid();
else if (part == "assembly") { tray(); lid(); board_ghost(); }
else if (part == "exploded") { color("gray") tray(); color("orange") translate([0, 0, 14]) lid(); }
else { // print layout: tray as-is, lid flipped roof-down
    translate([0, -out_y - 3, -out_z0]) tray();
    translate([0, out_y + 3, out_z1]) rotate([180, 0, 0]) lid();
}

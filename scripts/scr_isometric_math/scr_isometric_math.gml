/// @description scr_isometric_math
// Top-Down Gihren's Greed Flat-Top Hex Tactical Grid Projection & Exact Hex Hit-Testing
// Preserves iso_to_screen_* / screen_to_iso_* function signatures for full engine compatibility.

function iso_to_screen_x(_col, _row, _elev, _cam_x, _cam_y, _zoom) {
    var _hex_r = 34.0;
    var _dx = _hex_r * 1.5; // 51.0 px horizontal spacing between hex columns
    return floor((_col * _dx) * _zoom + _cam_x);
}

function iso_to_screen_y(_col, _row, _elev, _cam_x, _cam_y, _zoom) {
    var _hex_r = 34.0;
    var _dy = _hex_r * 1.7320508; // ~58.89 px vertical spacing between hex rows
    var _odd = (abs(floor(_col)) % 2 == 1) ? 0.5 : 0.0;
    return floor(((_row + _odd) * _dy) * _zoom + _cam_y);
}

function screen_to_iso_col(_sx, _sy, _cam_x, _cam_y, _zoom) {
    var _hex_r = 34.0;
    var _dx = _hex_r * 1.5;
    var _dy = _hex_r * 1.7320508;
    var _ax = (_sx - _cam_x) / max(0.1, _zoom);
    var _ay = (_sy - _cam_y) / max(0.1, _zoom);
    var _est_c = round(_ax / _dx);
    var _best_c = _est_c;
    var _best_d2 = 999999999;
    for (var dc = -1; dc <= 1; dc++) {
        var _c = _est_c + dc;
        var _odd = (abs(_c) % 2 == 1) ? 0.5 : 0.0;
        var _est_r = round((_ay / _dy) - _odd);
        for (var dr = -1; dr <= 1; dr++) {
            var _r = _est_r + dr;
            var _hx = _c * _dx;
            var _hy = (_r + _odd) * _dy;
            var _d2 = sqr(_ax - _hx) + sqr(_ay - _hy);
            if (_d2 < _best_d2) {
                _best_d2 = _d2;
                _best_c = _c;
            }
        }
    }
    return _best_c;
}

function screen_to_iso_row(_sx, _sy, _cam_x, _cam_y, _zoom) {
    var _hex_r = 34.0;
    var _dx = _hex_r * 1.5;
    var _dy = _hex_r * 1.7320508;
    var _ax = (_sx - _cam_x) / max(0.1, _zoom);
    var _ay = (_sy - _cam_y) / max(0.1, _zoom);
    var _est_c = round(_ax / _dx);
    var _best_r = 0;
    var _best_d2 = 999999999;
    for (var dc = -1; dc <= 1; dc++) {
        var _c = _est_c + dc;
        var _odd = (abs(_c) % 2 == 1) ? 0.5 : 0.0;
        var _est_r = round((_ay / _dy) - _odd);
        for (var dr = -1; dr <= 1; dr++) {
            var _r = _est_r + dr;
            var _hx = _c * _dx;
            var _hy = (_r + _odd) * _dy;
            var _d2 = sqr(_ax - _hx) + sqr(_ay - _hy);
            if (_d2 < _best_d2) {
                _best_d2 = _d2;
                _best_r = _r;
            }
        }
    }
    return _best_r;
}

/// @function draw_hex_batch_fill_verts(_cx, _cy, _rad, _col, _alpha)
/// @description Emits 6 triangles (18 vertices) for a flat-top hex into an active pr_trianglelist batch. Zero trig!
function draw_hex_batch_fill_verts(_cx, _cy, _rad, _col, _alpha) {
    var _rx = _rad;
    var _hx = _rad * 0.5;
    var _hy = _rad * 0.8660254;
    var _x0 = _cx + _rx, _y0 = _cy;
    var _x1 = _cx + _hx, _y1 = _cy + _hy;
    var _x2 = _cx - _hx, _y2 = _cy + _hy;
    var _x3 = _cx - _rx, _y3 = _cy;
    var _x4 = _cx - _hx, _y4 = _cy - _hy;
    var _x5 = _cx + _hx, _y5 = _cy - _hy;

    draw_vertex_color(_cx, _cy, _col, _alpha); draw_vertex_color(_x0, _y0, _col, _alpha); draw_vertex_color(_x1, _y1, _col, _alpha);
    draw_vertex_color(_cx, _cy, _col, _alpha); draw_vertex_color(_x1, _y1, _col, _alpha); draw_vertex_color(_x2, _y2, _col, _alpha);
    draw_vertex_color(_cx, _cy, _col, _alpha); draw_vertex_color(_x2, _y2, _col, _alpha); draw_vertex_color(_x3, _y3, _col, _alpha);
    draw_vertex_color(_cx, _cy, _col, _alpha); draw_vertex_color(_x3, _y3, _col, _alpha); draw_vertex_color(_x4, _y4, _col, _alpha);
    draw_vertex_color(_cx, _cy, _col, _alpha); draw_vertex_color(_x4, _y4, _col, _alpha); draw_vertex_color(_x5, _y5, _col, _alpha);
    draw_vertex_color(_cx, _cy, _col, _alpha); draw_vertex_color(_x5, _y5, _col, _alpha); draw_vertex_color(_x0, _y0, _col, _alpha);
}

/// @function draw_hex_batch_line_verts(_cx, _cy, _rad, _col, _alpha)
/// @description Emits 6 edges (12 vertices) for a flat-top hex into an active pr_linelist batch. Zero trig!
function draw_hex_batch_line_verts(_cx, _cy, _rad, _col, _alpha) {
    var _rx = _rad;
    var _hx = _rad * 0.5;
    var _hy = _rad * 0.8660254;
    var _x0 = _cx + _rx, _y0 = _cy;
    var _x1 = _cx + _hx, _y1 = _cy + _hy;
    var _x2 = _cx - _hx, _y2 = _cy + _hy;
    var _x3 = _cx - _rx, _y3 = _cy;
    var _x4 = _cx - _hx, _y4 = _cy - _hy;
    var _x5 = _cx + _hx, _y5 = _cy - _hy;

    draw_vertex_color(_x0, _y0, _col, _alpha); draw_vertex_color(_x1, _y1, _col, _alpha);
    draw_vertex_color(_x1, _y1, _col, _alpha); draw_vertex_color(_x2, _y2, _col, _alpha);
    draw_vertex_color(_x2, _y2, _col, _alpha); draw_vertex_color(_x3, _y3, _col, _alpha);
    draw_vertex_color(_x3, _y3, _col, _alpha); draw_vertex_color(_x4, _y4, _col, _alpha);
    draw_vertex_color(_x4, _y4, _col, _alpha); draw_vertex_color(_x5, _y5, _col, _alpha);
    draw_vertex_color(_x5, _y5, _col, _alpha); draw_vertex_color(_x0, _y0, _col, _alpha);
}

function draw_hex_polygon(_cx, _cy, _rad, _col, _alpha, _outline) {
    var _rx = _rad;
    var _hx = _rad * 0.5;
    var _hy = _rad * 0.8660254;
    if (!_outline) {
        draw_primitive_begin(pr_trianglefan);
        draw_vertex_color(_cx, _cy, _col, _alpha);
        draw_vertex_color(_cx + _rx, _cy, _col, _alpha);
        draw_vertex_color(_cx + _hx, _cy + _hy, _col, _alpha);
        draw_vertex_color(_cx - _hx, _cy + _hy, _col, _alpha);
        draw_vertex_color(_cx - _rx, _cy, _col, _alpha);
        draw_vertex_color(_cx - _hx, _cy - _hy, _col, _alpha);
        draw_vertex_color(_cx + _hx, _cy - _hy, _col, _alpha);
        draw_vertex_color(_cx + _rx, _cy, _col, _alpha);
        draw_primitive_end();
    } else {
        draw_primitive_begin(pr_linestrip);
        draw_vertex_color(_cx + _rx, _cy, _col, _alpha);
        draw_vertex_color(_cx + _hx, _cy + _hy, _col, _alpha);
        draw_vertex_color(_cx - _hx, _cy + _hy, _col, _alpha);
        draw_vertex_color(_cx - _rx, _cy, _col, _alpha);
        draw_vertex_color(_cx - _hx, _cy - _hy, _col, _alpha);
        draw_vertex_color(_cx + _hx, _cy - _hy, _col, _alpha);
        draw_vertex_color(_cx + _rx, _cy, _col, _alpha);
        draw_primitive_end();
    }
}

function iso_get_facing(_from_c, _from_r, _to_c, _to_r) {
    var _dc = _to_c - _from_c;
    var _dr = _to_r - _from_r;
    if (abs(_dc) >= abs(_dr)) {
        return (_dc >= 0) ? 0 : 3;
    } else {
        return (_dr >= 0) ? 1 : 2;
    }
}

function iso_is_back_facing(_dir) {
    return (_dir == 2 || _dir == 3);
}

function iso_distance(_c1, _r1, _c2, _r2) {
    // True odd-q flat-top hex distance via cube coordinates
    var _q1 = floor(_c1);
    var _r1_cube = floor(_r1) - floor((_q1 - (abs(_q1) % 2)) / 2);
    var _s1 = -_q1 - _r1_cube;

    var _q2 = floor(_c2);
    var _r2_cube = floor(_r2) - floor((_q2 - (abs(_q2) % 2)) / 2);
    var _s2 = -_q2 - _r2_cube;

    return max(abs(_q1 - _q2), abs(_r1_cube - _r2_cube), abs(_s1 - _s2));
}

function hex_get_neighbors(_c, _r) {
    var _ci = floor(_c);
    var _ri = floor(_r);
    if (abs(_ci) % 2 == 0) {
        return [
            [_ci + 1, _ri],
            [_ci + 1, _ri - 1],
            [_ci,     _ri - 1],
            [_ci - 1, _ri - 1],
            [_ci - 1, _ri],
            [_ci,     _ri + 1]
        ];
    } else {
        return [
            [_ci + 1, _ri + 1],
            [_ci + 1, _ri],
            [_ci,     _ri - 1],
            [_ci - 1, _ri],
            [_ci - 1, _ri + 1],
            [_ci,     _ri + 1]
        ];
    }
}

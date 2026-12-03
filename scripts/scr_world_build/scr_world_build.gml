function scr_world_get_building_at(_x,_y) {
    if (!instance_exists(obj_game)) return noone;
    var target = obj_game.world_index.build_index[$ scr_build_cell_key(_x,_y)];
    if (target == undefined || !instance_exists(target)) return noone;
    if (_x < target.x-target.grid_w*16 || _x >= target.x+target.grid_w*16
        || _y < target.y-target.grid_h*16 || _y >= target.y+target.grid_h*16) return noone;
    return target;
}

function scr_world_get_belt_at(_x,_y) {
    var cx = floor(_x/32)*32+16;
    var cy = floor(_y/32)*32+16;
    var key = string(cx)+":"+string(cy);
    if (!instance_exists(obj_game)) return noone;
    var target = obj_game.world_index.belt_index[$ key];
    if (target == undefined || !instance_exists(target)) return noone;
    if (!target.is_belt || !target.is_built || target.hp <= 0 || target.x != cx || target.y != cy) return noone;
    return target;
}

function scr_world_bridge_valid(_player,_x,_y) {
    var bx = floor(_x/64)*64+32;
    var by = floor(_y/64)*64+32;
    if (!instance_exists(_player) || bx<32 || by<32 || bx>room_width-32 || by>room_height-32) return false;
    if (point_distance(_player.x,_player.y,bx,by)>_player.range) return false;
    if (position_meeting(bx,by,obj_chao_grama) || position_meeting(bx,by,obj_chao_jangada)) return false;
    if (collision_rectangle(bx-32,by-32,bx+31,by+31,obj_parent_construcao,false,true) != noone) return false;
    var dirs = [[64,0],[-64,0],[0,64],[0,-64]];
    for (var i=0;i<4;i++) {
        var xx=bx+dirs[i][0]; var yy=by+dirs[i][1];
        if (position_meeting(xx,yy,obj_chao_grama) || position_meeting(xx,yy,obj_chao_jangada)) return true;
    }
    return false;
}

// A mesma regra verifica a celula na previa e no momento de construir.
function scr_world_build_valid(_player,_kind,_x,_y,_width,_height,_replace) {
    if (_kind == "bridge") return scr_world_bridge_valid(_player,_x,_y);
    if (!instance_exists(_player) || point_distance(_player.x,_player.y,_x,_y) > _player.range) return false;

    var _left = _x-_width*16;
    var _top = _y-_height*16;
    var _right = _x+_width*16;
    var _bottom = _y+_height*16;
    if (_left < 0 || _top < 0 || _right > room_width || _bottom > room_height) return false;

    var _deposit = false;
    if (_kind == "extrator_mineral") {
        with (obj_jazida) {
            if (x == _x && y == _y && reserve > 0) _deposit = true;
        }
        if (!_deposit) return false;
    } else {
        if (collision_rectangle(_left,_top,_right-1,_bottom-1,obj_parent_breakable,false,true) != noone) return false;
        with (obj_jazida) {
            if (_left < x+32 && _right > x-32 && _top < y+32 && _bottom > y-32) _deposit = true;
        }
        if (_deposit) return false;
    }

    for (var gy=_top+16; gy<_bottom; gy+=32) {
        for (var gx=_left+16; gx<_right; gx+=32) {
            if (instance_position(gx,gy,obj_chao_grama) == noone) return false;
            var _occupant = scr_world_get_building_at(gx,gy);
            if (_occupant != noone && _occupant != _replace) return false;
        }
    }
    return true;
}

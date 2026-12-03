var cx = gui_w / 2;

draw_set_halign(fa_center);
draw_set_valign(fa_middle);

// Na pausa, escurece o fundo inteiro
if (in_game) {
    draw_set_color(c_black);
    draw_set_alpha(0.7);
    draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
    draw_set_alpha(1);
}

// A área 1280x720 do menu fica centralizada na interface (qualquer proporção de tela)
var ui_x = (display_get_gui_width() - gui_w) / 2;
var ui_y = (display_get_gui_height() - gui_h) / 2;
matrix_set(matrix_world, matrix_build(ui_x, ui_y, 0, 0, 0, 0, 1, 1, 1));

// Título do jogo (fica escondido nas configurações)
draw_set_color(game_over ? c_red : c_white);
if (screen != "online_sync" && screen != "settings" && screen != "achievements" && screen != "statistics" && screen != "save_slots" && screen != "delete_save" && screen != "delete_all_data") {
    var title_scale = min(5, (gui_w-100)/max(1,string_width(title_text)));
    draw_text_transformed(cx, title_y, title_text, title_scale, title_scale, 0);
}
draw_set_color(c_white);

// Telas de infraestrutura online: indicação explícita de que o gameplay ainda não está liberado.
if (screen=="game_type" || string_pos("online_",screen)==1) {
    draw_set_color(make_color_rgb(13,21,31)); draw_rectangle(0,0,gui_w,gui_h,false);
    draw_set_color(c_white);
    var _title="Selecionar tipo de jogo";
    switch (screen) {
        case "online_account": _title="Dados da conta"; break;
        case "online_create": _title="Criar sala online"; break;
        case "online_join": _title="Entrar em sala online"; break;
        case "online_lobby": _title="Sala cooperativa"; break;
        case "online_friends": _title="Amigos"; break;
        case "online_cloud": _title="Backups da conta"; break;
        case "online_sync": _title="Automation0 cooperativo — beta"; break;
    }
    if(screen!="online_sync")draw_text_transformed(cx,88,_title,2,2,0);
    if (screen!="game_type") {
        if(screen!="online_sync")draw_text(cx,143,"Entre com sua conta para jogar com outros colonos.");
        if (online_field!="") draw_text(cx,190,"Digite o campo selecionado e pressione Enter.");
        if (screen=="online_account" && global.online_account!=undefined) {
            draw_text(cx,206,"Conta: "+global.online_account.email);
            draw_text(cx,237,"Código de amizade: "+global.online_account.friendCode);
        }
        if(screen=="online_join"&&array_length(online_rooms)==0)draw_text(cx,570,online_mine_mode?"Nenhuma sessão salva.":"Nenhuma sala disponível no momento.");
        if (screen=="online_lobby" && online_room!=undefined) {
            draw_text(cx,235,"Código da sala: "+online_room.id);
            draw_text(cx,274,"Jogadores: "+string(online_room.count)+" / "+string(online_room.maxPlayers));
            draw_text(cx,310,"Capacidade: "+string(online_room.maxPlayers)+"x | "+(online_room.listed?"Sala pública":"Sala privada"));
            if (online_show_password && online_password!="") draw_text(cx,420,"Senha desta sala: "+online_password);
        }
        if (screen=="online_sync") {
            // Mesmos sprites do single-player, câmera individual, sem executar a simulação local.
            var _self=sync_players[$ global.online_account.id];
            if(_self!=undefined && is_struct(sync_factory)){
                var _z=sync_zoom;
                var _x0=floor(sync_world_x(0)/64)*64,_y0=floor(sync_world_y(0)/64)*64;
                var _x1=sync_world_x(gui_w),_y1=sync_world_y(gui_h);
                for(var _tx=_x0;_tx<_x1;_tx+=64)for(var _ty=_y0;_ty<_y1;_ty+=64){
                    var _sx=sync_screen_x(_tx),_sy=sync_screen_y(_ty);
                    draw_sprite_ext(spr_oceano,0,_sx,_sy,_z,_z,0,c_white,1);
                    if(sync_modern()){
                        var _tile=sync_land_cells[$ string(floor(_tx/64))+":"+string(floor(_ty/64))];
                        if(_tile!=undefined){var _spr=_tile.bridge?spr_chao_jangada:spr_chao_grama;var _blend=_tile.bridge||_tile.biome=="mixed"?c_white:merge_color(c_white,scr_biome_color(_tile.biome),0.22);draw_sprite_ext(_spr,_tile.frame,_sx,_sy,_z,_z,0,_blend,1);}
                    }else if(_tx>=0&&_ty>=0&&_tx<sync_world_w&&_ty<sync_world_h){
                        var _frame=abs((_tx div 64)*37+(_ty div 64)*73) mod 16;
                        _frame=_frame<12?0:1+(_frame mod 3);
                        draw_sprite_part_ext(spr_chao_grama,_frame,0,0,min(64,sync_world_w-_tx),min(64,sync_world_h-_ty),_sx,_sy,_z,_z,c_white,1);
                    }
                }
                for(var _j=0;_j<array_length(sync_factory.belts);_j++){
                    var _b=sync_factory.belts[_j],_x=sync_screen_x(_b.x),_y=sync_screen_y(_b.y);
                    if(!sync_visible(_x,_y))continue;
                    var _kind=_b[$ "type"]==undefined?"esteira":_b.type;var _spr=asset_get_index("spr_"+_kind);if(_spr<0)_spr=spr_esteira;var _visual=scr_structure_view(_kind,-90*_b.dir);if(_visual==undefined)draw_sprite_ext(_spr,0,_x,_y,_z,_z,-90*_b.dir,c_white,1);else draw_sprite_ext(_spr,_visual.frame,_x,_y,_z*_visual.flip,_z,0,c_white,1);
                    if(is_real(_b[$ "hp"])&&_b.hp<100){draw_set_color(c_lime);draw_rectangle(_x-16,_y-24,_x-16+32*_b.hp/100,_y-21,false);draw_set_color(c_white);}
                    if(_b.buffer>0){var _item=is_array(_b[$ "items"])&&array_length(_b.items)>0?_b.items[0]:"plank";sync_icon(_item,_x,_y,18,1);}
                }
                if(is_array(sync_factory[$ "drops"]))for(var _j=0;_j<array_length(sync_factory.drops);_j++){
                    var _drop=sync_factory.drops[_j],_dx=sync_screen_x(_drop.x),_dy=sync_screen_y(_drop.y);
                    if(sync_visible(_dx,_dy)){sync_icon(_drop.kind,_dx,_dy,24);draw_set_color(c_white);draw_text_transformed(_dx+8,_dy+6,string(_drop.qty),0.65,0.65,0);}
                }
                // Ordenação por Y como no mundo local, sem recriar instâncias de produção.
                var _entities=[];
                for(var _j=0;_j<array_length(sync_factory.resources);_j++){
                    var _r=sync_factory.resources[_j];
                    var _spr=_r.kind=="jazida"?spr_jazida:(_r.kind=="log"?spr_arvore:(_r.kind=="stone"?spr_rock:asset_get_index("spr_"+(_r.kind=="branch"?"log":(_r.kind=="pebble"?"stone":_r.kind)))));
                    if(_spr>=0)array_push(_entities,{x:_r.x,y:_r.y,spr:_spr,frame:0,flip:1,who:"",own:false,hp:_r[$ "hp"],maxhp:_r[$ "hpMax"]});
                }
                var _sell=sync_factory.sell;
                array_push(_entities,{x:_sell.x,y:_sell.y,spr:spr_sell_box,frame:0,flip:1,who:"",own:false});
                var _ms=variable_struct_get_names(sync_machines);
                for(var _j=0;_j<array_length(_ms);_j++){
                    var _m=sync_machines[$ _ms[_j]];
                    var _spr=_m[$ "type"]==undefined?spr_serraria:asset_get_index("spr_"+_m.type);
                    if(_spr>=0){
                        var _dir=is_real(_m[$ "dir"])?_m.dir:0;
                        var _visual=is_string(_m[$ "type"])?scr_structure_view(_m.type,-90*_dir):undefined;
                        array_push(_entities,{x:_m.x,y:_m.y,spr:_spr,frame:_visual==undefined?0:_visual.frame,flip:_visual==undefined?1:_visual.flip,angle:_visual==undefined?-90*_dir:0,who:"",own:false,hp:_m[$ "hp"],maxhp:_m[$ "hpMax"]});
                    }
                }
                var _ps=variable_struct_get_names(sync_players);
                var _run=[spr_player_running1,spr_player_running2,spr_player_running3,spr_player_running4,spr_player_running5];
                for(var _j=0;_j<array_length(_ps);_j++){
                    var _p=sync_players[$ _ps[_j]],_v=sync_visual[$ _ps[_j]];
                    if(!_p.online)continue;
                    if(_v==undefined)_v={x:_p.x,y:_p.y,frame:0,flip:1,moving:false};
                    var _spr=_v.moving?_run[_v.frame]:spr_player;
                    var _frame=_v.moving?(floor(current_time/100) mod max(1,sprite_get_number(_spr))):_v.frame;
                    array_push(_entities,{x:_v.x,y:_v.y,spr:_spr,frame:_frame,flip:_v.flip,who:"Colono "+string(_j+1),own:_p.id==global.online_account.id});
                }
                array_sort(_entities,function(_a,_b){return sign(_a.y-_b.y);});
                for(var _j=0;_j<array_length(_entities);_j++){
                    var _e=_entities[_j],_x=sync_screen_x(_e.x),_y=sync_screen_y(_e.y);
                    if(!sync_visible(_x,_y))continue;
                    draw_sprite_ext(_e.spr,_e.frame,_x,_y,_z*_e.flip,_z,is_real(_e[$ "angle"])?_e.angle:0,c_white,1);
                    if(is_real(_e[$ "hp"])&&is_real(_e[$ "maxhp"])&&_e.maxhp>0&&_e.hp<_e.maxhp){
                        draw_set_color(c_black);draw_rectangle(_x-18,_y-30,_x+18,_y-25,false);
                        draw_set_color(c_lime);draw_rectangle(_x-17,_y-29,_x-17+34*clamp(_e.hp/_e.maxhp,0,1),_y-26,false);draw_set_color(c_white);
                    }
                    if(_e.who!=""&&!_e.own){draw_set_color(c_black);draw_text(_x+1,_y-35,_e.who);draw_set_color(c_white);draw_text(_x,_y-36,_e.who);}
                }
                if(sync_selected>=0&&sync_build!=""&&!sync_paused){
                    var _mx=device_mouse_x_to_gui(0)-ui_x,_my=device_mouse_y_to_gui(0)-ui_y;
                    var _wx=sync_modern()?floor(sync_world_x(_mx)/64)*64+32:round(sync_world_x(_mx)/64)*64,_wy=sync_modern()?floor(sync_world_y(_my)/64)*64+32:round(sync_world_y(_my)/64)*64;
                    var _kind=sync_hotbar[sync_selected],_spr=_kind=="bridge"?spr_chao_jangada:asset_get_index("spr_"+_kind);
                    var _ok=point_distance(_self.x,_self.y,_wx,_wy)<=(sync_modern()?224:180)&&_wx>=48&&_wy>=48&&_wx<=sync_world_w-48&&_wy<=sync_world_h-48&&sync_qty(_kind)>0;
                    if(sync_modern()){var _tile=sync_land_cells[$ string(floor(_wx/64))+":"+string(floor(_wy/64))];_ok=_ok&&(_kind=="bridge"?_tile==undefined:_tile!=undefined);}
                    if(_spr>=0)draw_sprite_ext(_spr,0,sync_screen_x(_wx)-(_kind=="bridge"?32*_z:0),sync_screen_y(_wy)-(_kind=="bridge"?32*_z:0),_z,_z,(string_pos("esteira",_kind)==1||_kind=="divisor"||_kind=="unificador")?-90*sync_dir:0,_ok?c_white:c_red,0.55);
                }
                // HUD com o mesmo layout de dia, tempo, moedas e imposto do jogo local.
                draw_set_halign(fa_left);draw_set_valign(fa_top);
                draw_set_color(c_black);draw_set_alpha(0.55);draw_rectangle(16,16,292,132,false);draw_set_alpha(1);
                draw_set_color(c_white);draw_text_transformed(28,24,"Dia "+string(sync_factory.day),1.5,1.5,0);
                var _secs=sync_factory.seconds mod 60;
                draw_text(28,58,"Tempo: "+string(sync_factory.seconds div 60)+":"+(_secs<10?"0":"")+string(_secs));
                draw_text(28,80,"Moedas: "+string(sync_factory.money));
                draw_set_color(sync_factory.money>=sync_factory.tax?c_lime:c_red);draw_text(28,102,"Imposto de hoje: "+string(sync_factory.tax));
                draw_set_color(make_color_rgb(49,59,63));draw_rectangle(28,123,280,127,false);
                draw_set_color(sync_factory.money>=sync_factory.tax?make_color_rgb(111,194,142):make_color_rgb(210,168,84));
                draw_rectangle(28,123,28+252*clamp(sync_factory.money/max(1,sync_factory.tax),0,1),127,false);
                draw_set_color(c_white);
                if(sync_panel==""&&sync_target==""&&!sync_paused&&!is_struct(sync_factory.vote)&&!sync_factory.ended){draw_set_halign(fa_center);draw_text_transformed(gui_w/2,sync_hot_y-23,sync_build!=""?"Clique para construir | botão direito cancela":"Colete com o botão esquerdo · interaja com o direito · venda na caixa",0.8,0.8,0);draw_set_halign(fa_left);}
                for(var _h=0;_h<10;_h++){
                    var _bx=sync_hot_x+_h*36,_by=sync_hot_y,_kind=sync_hotbar[_h];
                    draw_set_color(_h==sync_selected?make_color_rgb(103,85,31):make_color_rgb(46,51,57));draw_rectangle(_bx,_by,_bx+34,_by+34,false);
                    draw_set_color(_h==sync_selected?c_yellow:c_gray);draw_rectangle(_bx,_by,_bx+34,_by+34,true);
                    if(_h==sync_selected)draw_rectangle(_bx+1,_by+1,_bx+33,_by+33,true);
                    if(_kind!=""){var _qty=sync_qty(_kind);sync_icon(_kind,_bx+17,_by+17,34,_qty>0?1:0.35);draw_set_color(c_white);draw_text_transformed(_bx+17,_by+20,string(_qty),0.65,0.65,0);}
                    draw_set_color(c_white);draw_text_transformed(_bx+2,_by+1,string((_h+1) mod 10),0.65,0.65,0);
                }
                var _m=sync_target==""?undefined:sync_machines[$ sync_target];
                if(is_struct(sync_factory.vote)||sync_paused||sync_factory.ended||sync_need_resume){
                    draw_set_color(c_black);draw_set_alpha(0.7);draw_rectangle(0,0,gui_w,gui_h,false);draw_set_alpha(1);
                    draw_set_halign(fa_center);draw_set_valign(fa_middle);draw_set_color(c_white);
                    if(is_struct(sync_factory.vote)&&!sync_need_resume){
                        draw_text_transformed(gui_w/2,235,"Melhoria diária",2,2,0);
                        draw_text(gui_w/2,282,(sync_factory.vote[$ "canVote"]==false?"Aguarde a próxima rodada":(sync_factory.vote.ownConfirmed?"Voto confirmado; aguardando os demais":"Clique na carta e novamente para confirmar"))+" — "+string(ceil(sync_factory.vote.remainingMs/1000))+"s");
                    }else{
                        draw_text_transformed(gui_w/2,220,sync_need_resume?"Conexão interrompida":(sync_factory.ended?"Expedição encerrada":"Jogo pausado"),2,2,0);
                        if(sync_paused&&!sync_factory.ended&&!sync_need_resume)draw_text(gui_w/2,260,"O mundo continua enquanto houver jogadores conectados.");
                    }
                }else if(_m!=undefined||sync_panel=="sell"){
                    draw_set_color(make_color_rgb(28,36,43));draw_rectangle(920,180,1260,686,false);
                    draw_set_color(c_gray);draw_rectangle(920,180,1260,686,true);
                    draw_set_color(c_white);draw_set_halign(fa_center);draw_set_valign(fa_middle);
                    if(_m!=undefined){
                        draw_text_transformed(1090,203,_m[$ "name"]==undefined?"Serraria":_m.name,1.2,1.2,0);
                        if(_m[$ "type"]!=undefined){
                            var _rows=[_m.recipe,_m.ingredients,_m.inputs,_m.outputs,_m.powerStatus];
                            for(var _j=0;_j<array_length(_rows);_j++){var _line=string(_rows[_j]);var _fit=min(0.8,310/max(1,string_width(_line)));draw_text_transformed(1090,224+_j*14,_line,_fit,_fit,0);}
                        }else draw_text(1090,245,"Madeira: "+string(_m.input)+" | Tábuas: "+string(_m.output));
                    }else{
                        draw_text_transformed(1090,220,"Caixa de venda",1.2,1.2,0);
                        var _sale=sync_sell_pick();if(_sale!=undefined)draw_text(1090,275,string(_sale.price)+" moeda(s) por unidade");
                    }
                }else if(sync_panel=="land"&&sync_modern()){
                    var _l=sync_factory.land,_p=sync_land_layout(),_cell=_p.cell;
                    draw_set_color(make_color_rgb(18,31,43));draw_rectangle(0,0,gui_w,gui_h,false);
                    draw_set_halign(fa_center);draw_set_valign(fa_middle);draw_set_color(c_white);draw_text_transformed(gui_w/2,32,"Comprar ilhas",1.7,1.7,0);draw_text(gui_w/2,60,string(sync_factory.money)+" moedas");
                    for(var _j=0;_j<array_length(_l.sectors);_j++){var _s=_l.sectors[_j],_bx=_p.x+_s.left*_cell,_by=_p.y+_s.top*_cell,_ex=_p.x+_s.right*_cell,_ey=_p.y+_s.bottom*_cell;draw_set_color(make_color_rgb(23,40,55));draw_rectangle(_bx,_by,_ex-1,_ey-1,false);
                        for(var _k=0;_k<array_length(_s.tiles);_k++){var _t=_s.tiles[_k],_tx=_p.x+_t.tx*_cell,_ty=_p.y+_t.ty*_cell;draw_set_color(merge_color(scr_biome_color(_s.biome),make_color_rgb(23,40,55),_s.owned?0:(_s.canBuy?0.22:0.62)));draw_rectangle(_tx,_ty,_tx+_cell-1,_ty+_cell-1,false);}
                        draw_set_color(c_gray);draw_rectangle(_bx,_by,_ex-1,_ey-1,true);if(_s.owned||_s.canBuy){var _label=scr_biome_name(_s.biome)+" · "+(_s.owned?"Adquirida":string(_s.price)+" moedas");var _fit=min(0.85,(_ex-_bx-8)/max(1,string_width(_label)));draw_set_color(c_white);draw_text_transformed((_bx+_ex)/2,(_by+_ey)/2,_label,_fit,_fit,0);}}
                    draw_set_color(c_white);draw_text(gui_w/2,gui_h-40,"Clique numa ilha vizinha para comprar | Esc / botão direito: voltar");
                }else if(sync_panel=="inventory"){
                    if(sync_modern()){draw_set_color(make_color_rgb(46,51,57));draw_rectangle(24,140,172,170,false);draw_set_color(c_white);draw_set_halign(fa_center);draw_set_valign(fa_middle);draw_text(98,155,"Comprar ilhas");}
                    draw_set_color(make_color_rgb(28,36,43));draw_rectangle(24,180,730,520,false);
                    draw_set_color(c_gray);draw_rectangle(24,180,730,520,true);
                    draw_set_color(c_white);draw_set_halign(fa_left);draw_set_valign(fa_top);
                    draw_text(36,190,"Inventário (clique na construção)");draw_text(392,190,"Fabricação");
                    var _craft_list=sync_craft_list();
                    for(var _j=0;_j<80;_j++){
                        var _ix=36+(_j mod 10)*32,_iy=220+(_j div 10)*32,_cx=392+(_j mod 10)*32;
                        draw_sprite(spr_inventory,0,_ix,_iy);draw_sprite(spr_inventory,0,_cx,_iy);
                        if(_j<array_length(sync_factory.inventoryLabels)){var _it=sync_factory.inventoryLabels[_j];sync_icon(_it.id,_ix+16,_iy+16,32);draw_set_color(c_white);draw_text_transformed(_ix+14,_iy+18,string(_it.qty),0.65,0.65,0);}
                        var _idx=sync_craft_scroll*10+_j;
                        if(_idx<array_length(_craft_list)){var _cat=_craft_list[_idx];sync_icon(_cat.id,_cx+16,_iy+16,32);}
                    }
                    var _max_row=max(0,ceil(array_length(_craft_list)/10)-8);
                    if(_max_row>0){draw_set_color(make_color_rgb(30,37,44));draw_rectangle(714,220,727,475,false);draw_set_color(c_gray);var _thumb_y=220+235*sync_craft_scroll/_max_row;draw_rectangle(714,_thumb_y,727,_thumb_y+20,false);draw_set_color(c_white);}
                    var _hover=sync_craft_hit(device_mouse_x_to_gui(0)-ui_x,device_mouse_y_to_gui(0)-ui_y);
                    if(_hover!=undefined){var _line=_hover.name+" — "+_hover.cost+(sync_modern()?" | "+string(_hover.seconds)+"s | x"+string(_hover.qty):"");draw_set_color(c_white);var _fit=min(0.85,676/max(1,string_width(_line)));draw_text_transformed(36,481,_line,_fit,_fit,0);}
                    draw_set_color(c_white);draw_text_transformed(36,504,sync_modern()?"Clique: fabricar | Shift: 5 lotes | 1–0: fixar construção":"Clique para fabricar | Passe o mouse e pressione 1–0 para fixar na barra",0.75,0.75,0);
                    if(sync_modern()&&is_array(sync_factory[$ "craftQueue"])){
                        draw_set_color(make_color_rgb(28,36,43));draw_rectangle(24,524,730,594,false);draw_set_color(c_white);
                        for(var _j=0;_j<min(19,array_length(sync_factory.craftQueue));_j++){var _o=sync_factory.craftQueue[_j],_x=36+_j*36;draw_sprite(spr_inventory,0,_x,535);sync_icon(_o.product,_x+16,551,32);draw_set_color(c_lime);draw_rectangle(_x,565,_x+32*(1-clamp(_o.remaining/max(1,_o.duration),0,1)),568,false);}
                        draw_set_color(c_white);draw_text_transformed(36,574,"Fila pessoal — clique no pedido para cancelar",0.75,0.75,0);
                    }
                }
                draw_set_halign(fa_center);draw_set_valign(fa_middle);draw_set_color(c_white);
            }
        }
        if (screen=="online_cloud") draw_text(cx,195,online_cloud_revision<0?"Consulte o slot antes de transferir.":("Revisão do backup: "+string(online_cloud_revision)));
        if (online_notice!="") {
            draw_set_color(c_yellow);
            var _fit=min(0.9,1100/max(1,string_width(online_notice)));
            draw_text_transformed(cx,screen=="online_sync"?158:620,online_notice,_fit,_fit,0);
        }
        draw_set_color(c_white);
    }
}
// Tela de fim de jogo: o que aconteceu (dados guardados pelo obj_game)
if (screen == "game_over") {
    draw_text_transformed(cx, 225, "Sem dinheiro para o imposto do dia " + string(obj_game.day), 1.5, 1.5, 0);
    draw_text_transformed(cx, 255, "Imposto: " + string(obj_game.failed_tax) + "   Moedas: " + string(obj_game.money), 1.5, 1.5, 0);
    draw_text_transformed(cx, 285, "Dias sobrevividos: " + string(obj_game.days_survived), 1.5, 1.5, 0);
    // Seed do mundo que acabou, para o jogador poder repeti-la depois
    draw_text_transformed(cx, 315, "Seed deste mundo: " + string(global.world_seed), 1.5, 1.5, 0);
}

// Seletor de mundos: quatro linhas, com molduras discretas e fundo apenas nos saves ocupados.
if (screen == "save_slots" || screen == "delete_save") {
    draw_set_color(make_color_rgb(13, 21, 31));
    draw_rectangle(0, 0, gui_w, gui_h, false);
    draw_set_color(make_color_rgb(207, 215, 222));
    draw_text_transformed(cx, 76, screen == "save_slots" ? "Selecionar mundo" : "Excluir mundo", 2.6, 2.6, 0);
    draw_set_color(make_color_rgb(119, 142, 156));
    draw_line(cx-260,110,cx-25,110);
    draw_line(cx+25,110,cx+260,110);
    draw_line(cx,103,cx+7,110);
    draw_line(cx+7,110,cx,117);
    draw_line(cx,117,cx-7,110);
    draw_line(cx-7,110,cx,103);
    if (screen == "save_slots") {
        if (slot_notice != "") {
            draw_set_color(c_yellow);
            draw_text_transformed(cx, 124, slot_notice, 0.8, 0.8, 0);
        }
    } else {
        draw_set_color(c_white);
        draw_text_transformed(cx, 270, "Excluir o mundo " + string(delete_save_slot) + "?", 1.7, 1.7, 0);
        draw_text(cx, 320, "O progresso deste mundo será perdido. As conquistas permanecem.");
        draw_text(cx, 350, "Esta ação não pode ser desfeita.");
    }
    draw_set_color(c_white);
}

// Conquistas de carreira: dados persistentes, separados dos marcos de cada mundo.
if (screen == "statistics") {
    draw_set_halign(fa_center);draw_set_color(c_white);draw_text_transformed(cx,88,"Estatísticas de carreira",2.1,2.1,0);
    draw_text(cx,135,"Dias jogados = ciclos de 120 segundos concluídos");
    var _local=global.automation_profile.statistics;
    var _labels=["Dias jogados","Maior dia alcançado","Maior saldo de moedas"];
    var _keys=["days_played","best_day","max_money"];
    for(var _side=0;_side<2;_side++){
        var _x=180+_side*470;var _data=_side==0?_local:online_statistics;
        draw_set_color(make_color_rgb(38,47,58));draw_rectangle(_x,192,_x+450,550,false);
        draw_set_color(c_white);draw_text_transformed(_x+225,220,_side==0?"Single-player":"Multiplayer",1.5,1.5,0);
        for(var _j=0;_j<3;_j++){
            var _y=290+_j*78;draw_set_color(c_silver);draw_text(_x+225,_y,_labels[_j]);
            draw_set_color(c_white);draw_text_transformed(_x+225,_y+30,is_struct(_data)?string(_data[$ _keys[_j]]):"—",1.45,1.45,0);
        }
    }
    draw_set_color(c_silver);
    var _stats_status = "Entre na conta para consultar os recordes online.";
    if(global.online_session!="") _stats_status="Recordes online registrados pelo servidor.";
    if(online_request!=-1) _stats_status="Carregando estatísticas online...";
    else if(!is_struct(online_statistics) && online_notice!="") _stats_status=online_notice;
    draw_text_transformed(cx,585,_stats_status,min(1,1100/max(1,string_width(_stats_status))),min(1,1100/max(1,string_width(_stats_status))),0);
} else if (screen == "achievements") {
    var catalog = profile_catalog();
    var unlocked = 0;
    for (var i = 0; i < array_length(catalog); i++) {
        if (profile_has(catalog[i].key)) unlocked += 1;
    }
    draw_text_transformed(cx, 72, "Conquistas", 2.5, 2.5, 0);
    draw_text(cx, 114, string(unlocked) + " / " + string(array_length(catalog)) + " desbloqueadas");
    var _next_island=0;
    var _island_types=["forest","mineral","plants","fauna","highlands"];
    for (var _j=0;_j<array_length(_island_types);_j++) {
        var _need=profile_island_requirement(_island_types[_j]);
        if (_need>unlocked && (_next_island==0 || _need<_next_island)) _next_island=_need;
    }
    draw_text(cx,140,"Recorde clássico: dia "+string(global.automation_profile.best_day)+" | "+(_next_island>0?"Próxima ilha: "+string(unlocked)+"/"+string(_next_island)+" conquistas":"Todos os tipos liberados"));
    draw_set_color(make_color_rgb(42, 52, 62));
    draw_rectangle(180, 162, 1100, 174, false);
    draw_set_color(c_lime);
    draw_rectangle(180, 162, 180 + 920 * unlocked / max(1, array_length(catalog)), 174, false);
    var _first=achievement_page*10;
    for (var i = _first; i < min(_first+10,array_length(catalog)); i++) {
        var goal = catalog[i];
        var done = profile_has(goal.key);
        var _local=i-_first;
        var bx = 180 + (_local mod 2) * 470;
        var by = 190 + (_local div 2) * 83;
        draw_set_color(done ? make_color_rgb(38, 72, 56) : make_color_rgb(38, 47, 58));
        draw_rectangle(bx, by, bx + 450, by + 72, false);
        draw_set_color(done ? c_lime : c_gray);
        draw_rectangle(bx, by, bx + 450, by + 72, true);
        draw_set_halign(fa_left);
        var heading = goal.name;
        var fit = min(1.15, 420 / max(1, string_width(heading)));
        draw_text_transformed(bx + 14, by + 15, heading, fit, fit, 0);
        draw_set_color(c_white);
        fit = min(0.85, 420 / max(1, string_width(goal.hint)));
        draw_text_transformed(bx + 14, by + 35, goal.hint, fit, fit, 0);
        draw_set_color(done ? c_lime : c_silver);
        var _cat=goal[$ "category"];
        var _reward=profile_reward_text(goal.key);
        var _status=_reward!=""?(done?"Liberou: ":"Libera: ")+_reward:(done?"DESBLOQUEADA":"BLOQUEADA")+(_cat==undefined?"":" · "+_cat);
        var _fit=min(0.72,420/max(1,string_width(_status)));
        draw_text_transformed(bx+14,by+55,_status,_fit,_fit,0);
    }
    draw_set_halign(fa_center);
    draw_set_color(c_white);
    draw_text(cx,612,"Página "+string(achievement_page+1)+" / "+string(ceil(array_length(catalog)/10)));
}
if (screen == "new_game") {
    draw_text(172,328,"Tipo de ilha ("+string(profile_achievement_count())+")");
    draw_text(1107,328,"Economia");
}
// Subtítulo da tela atual
if (screen == "new_game") {
    draw_text_transformed(cx, 250, "Novo jogo", 2, 2, 0);
}
if (screen == "settings") {
    draw_text_transformed(cx, 80, "Configurações", 2, 2, 0);
}

if (screen == "settings" && settings_tab == "data") {
    draw_set_color(c_white);
    draw_text_transformed(cx,245,"Dados da conta e progresso local",1.45,1.45,0);
    draw_text(cx,285,"Todos os quatro mundos, conquistas, recordes e desbloqueios.");
    draw_text(cx,310,"As preferências de vídeo, som e controles serão mantidas.");
    if (in_game) {
        draw_set_color(c_yellow);
        draw_text(cx,450,"Volte ao menu inicial para apagar os dados com segurança.");
    }
    if (data_notice != "") {
        draw_set_color(c_yellow);
        var _data_scale=min(0.9,1000/max(1,string_width(data_notice)));
        draw_text_transformed(cx,535,data_notice,_data_scale,_data_scale,0);
    }
    draw_set_color(c_white);
}
if (screen == "delete_all_data") {
    draw_set_color(make_color_rgb(19,27,36));
    draw_rectangle(0,0,gui_w,gui_h,false);
    draw_set_color(c_red);
    draw_text_transformed(cx,245,"Apagar todos os dados?",1.8,1.8,0);
    draw_set_color(c_white);
    draw_text(cx,300,"Todos os mundos, cópias de recuperação, conquistas e recordes serão excluídos.");
    draw_text(cx,330,"As preferências do jogo permanecem. Esta ação não pode ser desfeita.");
}

// Tela de saída: pergunta de confirmação
if (screen == "quit") {
    if (in_game) {
        draw_text_transformed(cx, 320, "Tem certeza que deseja sair para o menu?", 2, 2, 0);
        draw_text(cx, 365, "O jogo já está salvo");
    } else {
        draw_text_transformed(cx, 320, "Tem certeza que deseja sair do jogo?", 2, 2, 0);
    }
}

// Tela de novo jogo: campo da seed
if (screen == "new_game") {
    var cursor = ((current_time div 500) mod 2 == 0) ? "_" : " ";
    draw_text_transformed(cx, 310, "Seed do mundo (opcional; vazio = aleatória)", 1.25, 1.25, 0);
    draw_set_color(c_black);
    draw_rectangle(cx - 180, 340, cx + 180, 385, false);
    draw_set_color(c_white);
    draw_rectangle(cx - 180, 340, cx + 180, 385, true);
    draw_text_transformed(cx, 363, seed_input + cursor, 1.25, 1.25, 0);

    // O novo mundo ocupará somente o slot escolhido.
    draw_set_color(make_color_rgb(165, 190, 203));
    draw_text(cx, 280, "Mundo " + string(selected_save_slot) + " — novo save");
    draw_set_color(c_white);
}

// Aba de controles: nota das teclas fixas, na coluna das legendas, logo abaixo da última linha
if (screen == "settings" && settings_tab == "controls") {
    var note_x = row_x - 20;
    var note_y = row_y + row_step * (array_length(control_actions) + 1) + 4;
    draw_set_halign(fa_right);
    draw_text(note_x, note_y, "Teclas fixas:");
    draw_text(note_x, note_y + 20, "Esc - pausar");
    draw_text(note_x, note_y + 40, "Direito - interagir / cancelar");
    draw_text(note_x, note_y + 60, "Clique esquerdo - atacar");
    draw_set_halign(fa_center);
}

// Aba de som: legenda e barra do volume geral
if (screen == "settings" && settings_tab == "audio") {
    var volume = global.settings.audio.master_volume;
    var bar_center_y = volume_bar_y + volume_bar_h / 2;

    // Legenda à esquerda
    draw_set_halign(fa_right);
    draw_text_transformed(volume_bar_x - 20, bar_center_y, "Volume geral", 1.5, 1.5, 0);

    // Trilho, parte preenchida e botão deslizante
    draw_set_color(make_color_rgb(35, 60, 90));
    draw_rectangle(volume_bar_x, bar_center_y - 6, volume_bar_x + volume_bar_w, bar_center_y + 6, false);
    draw_set_color(make_color_rgb(70, 110, 150));
    draw_rectangle(volume_bar_x, bar_center_y - 6, volume_bar_x + volume_bar_w * volume, bar_center_y + 6, false);
    draw_set_color(c_white);
    draw_rectangle(volume_bar_x, bar_center_y - 6, volume_bar_x + volume_bar_w, bar_center_y + 6, true);
    draw_rectangle(volume_bar_x + volume_bar_w * volume - 6, bar_center_y - 14, volume_bar_x + volume_bar_w * volume + 6, bar_center_y + 14, false);

    // Porcentagem à direita da barra
    draw_set_halign(fa_left);
    draw_text_transformed(volume_bar_x + volume_bar_w + 20, bar_center_y, string(round(volume * 100)) + "%", 1.5, 1.5, 0);
    draw_set_halign(fa_center);
}

// Botões
for (var i = 0; i < array_length(buttons); i++) {
    var button = buttons[i];

    if (variable_struct_exists(button,"save_slot")) {
        var info = save_summaries[button.save_slot-1];
        var card_x = button.x;
        var card_y = button.y;
        var card_w = button.w;
        var card_h = button.h;
        var hot = i == hover_index;
        var edge = hot ? make_color_rgb(220, 229, 232) : make_color_rgb(102, 125, 141);

        if (info.status != "empty") {
            draw_set_color(info.status == "invalid" ? make_color_rgb(55, 39, 45) : make_color_rgb(35, 53, 66));
            draw_rectangle(card_x,card_y,card_x+card_w,card_y+card_h,false);
        } else if (hot) {
            draw_set_alpha(0.15);
            draw_set_color(make_color_rgb(126, 157, 174));
            draw_rectangle(card_x,card_y,card_x+card_w,card_y+card_h,false);
            draw_set_alpha(1);
        }
        draw_set_color(edge);
        draw_rectangle(card_x,card_y,card_x+card_w,card_y+card_h,true);
        draw_line(card_x+8,card_y+8,card_x+card_w-8,card_y+8);
        draw_line(card_x+8,card_y+card_h-8,card_x+card_w-8,card_y+card_h-8);
        var mid_y = card_y+card_h/2;
        draw_triangle(card_x,mid_y-6,card_x+6,mid_y,card_x,mid_y+6,false);
        draw_triangle(card_x,mid_y-6,card_x-6,mid_y,card_x,mid_y+6,false);
        var end_x = card_x+card_w;
        draw_triangle(end_x,mid_y-6,end_x+6,mid_y,end_x,mid_y+6,false);
        draw_triangle(end_x,mid_y-6,end_x-6,mid_y,end_x,mid_y+6,false);

        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_set_color(info.status == "empty" ? make_color_rgb(140,160,172) : c_white);
        draw_text_transformed(card_x+58,card_y+card_h/2,string(button.save_slot),2.1,2.1,0);
        draw_set_color(edge);
        draw_line(card_x+108,card_y+18,card_x+108,card_y+card_h-18);
        draw_set_halign(fa_left);
        if (info.status == "saved") {
            draw_set_color(c_white);
            draw_text_transformed(card_x+132,card_y+29,"Mundo " + string(button.save_slot),1.35,1.35,0);
            draw_set_color(make_color_rgb(194, 208, 219));
            var mode_text = "Clássico";
            if (info.economy == "industry") mode_text = "Industrial";
            if (info.economy == "free") mode_text = "Leve";
            draw_text_transformed(card_x+132,card_y+67,mode_text,0.9,0.9,0);
            draw_set_halign(fa_right);
            draw_set_color(c_white);
            var day_text = "Dia " + string(info.day);
            var day_scale = min(1.15,230/max(1,string_width(day_text)));
            draw_text_transformed(card_x+card_w-24,card_y+29,day_text,day_scale,day_scale,0);
            draw_set_color(make_color_rgb(239, 207, 136));
            var money_text = string(info.money) + " moedas";
            var money_scale = min(1.05,230/max(1,string_width(money_text)));
            draw_text_transformed(card_x+card_w-24,card_y+67,money_text,money_scale,money_scale,0);
        } else {
            draw_set_color(info.status == "invalid" ? c_yellow : make_color_rgb(185, 201, 211));
            draw_text_transformed(card_x+132,card_y+card_h/2,info.status == "invalid" ? "Save inválido" : "Novo jogo",1.25,1.25,0);
        }
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_set_alpha(1);
        draw_set_color(c_white);
        continue;
    }

    // Botão desativado fica meio transparente
    draw_set_alpha(button.enabled ? 1 : 0.4);

    // Fundo (mais claro sob o mouse) e borda
    draw_set_color((i == hover_index) ? make_color_rgb(70, 110, 150) : make_color_rgb(35, 60, 90));
    draw_rectangle(button.x, button.y, button.x + button.w, button.y + button.h, false);
    draw_set_color(c_white);
    draw_rectangle(button.x, button.y, button.x + button.w, button.y + button.h, true);

    // Texto do botão (em amarelo: tecla esperando ou resolução escolhida na lista)
    var is_waiting = (string_pos("bind_", button.id) == 1 && waiting_key != "" && button.id == "bind_" + waiting_key);
    var is_selected = (variable_struct_exists(button, "selected") && button.selected);
    if (is_waiting || is_selected) draw_set_color(c_yellow);
    var label_pad = variable_struct_exists(button, "has_arrow") || string_pos("res_option_", button.id) == 1 ? 66 : 20;
    var label_scale = min(1.25, min((button.w - label_pad) / max(1, string_width(button.label)), (button.h - 10) / max(1, string_height(button.label))));
    draw_text_transformed(button.x + button.w / 2, button.y + button.h / 2, button.label, label_scale, label_scale, 0);
    draw_set_color(c_white);

    // Legenda à esquerda do botão (linhas das configurações)
    if (button.caption != "") {
        draw_set_halign(fa_right);
        draw_text_transformed(button.x - 20, button.y + button.h / 2, button.caption, 1.25, 1.25, 0);
        draw_set_halign(fa_center);
    }

    // Setas pequenas nas pontas da lista de resoluções quando há mais itens para rolar
    if (variable_struct_exists(button, "more_above") && button.more_above) {
        draw_triangle(button.x + button.w - 32, button.y + 24, button.x + button.w - 16, button.y + 24, button.x + button.w - 24, button.y + 14, false);
    }
    if (variable_struct_exists(button, "more_below") && button.more_below) {
        draw_triangle(button.x + button.w - 32, button.y + 16, button.x + button.w - 16, button.y + 16, button.x + button.w - 24, button.y + 26, false);
    }

    // Setinha à direita da caixa de resolução (aponta para cima com a lista aberta)
    if (variable_struct_exists(button, "has_arrow")) {
        var arrow_x = button.x + button.w - 24;
        var arrow_y = button.y + button.h / 2;
        if (dropdown_open) {
            draw_triangle(arrow_x - 8, arrow_y + 4, arrow_x + 8, arrow_y + 4, arrow_x, arrow_y - 6, false);
        } else {
            draw_triangle(arrow_x - 8, arrow_y - 4, arrow_x + 8, arrow_y - 4, arrow_x, arrow_y + 6, false);
        }
    }
}

// Tooltip sobre as opções disponíveis, desenhado por último sobre o menu.
if (screen=="new_game" && hover_index>=0 && hover_index<array_length(buttons)) {
    var _tip_button=buttons[hover_index];
    var _tip_id=_tip_button.id;
    var _tip_lines=[];
    var _tip_title="";
    var _tip_island=string_pos("scenario_",_tip_id)==1;
    if (_tip_button.enabled && _tip_island) {
        var _kind=string_delete(_tip_id,1,9);
        var _rules=scr_island_rules(_kind);
        _tip_title=_kind=="forest"?"Ilha florestal":(_kind=="stone"?"Ilha rochosa":(_kind=="fertile"?"Ilha fértil":(_kind=="highlands"?"Terras altas":"Ilha equilibrada")));
        _tip_lines=[
            {label:"Geração: "+string(round(_rules.spawn_speed*100))+"% da padrão",tone:_rules.spawn_speed>1?1:(_rules.spawn_speed<1?-1:0)},
            {label:"Capacidade base: 4 vagas por ilha (Leve: 6)",tone:0},
            {label:"Reserva por jazida: "+string(round(150*_rules.reserve_factor))+" blocos",tone:_rules.reserve_factor>1?1:(_rules.reserve_factor<1?-1:0)},
            {label:"Peso de sorteio de jazidas: "+string(round(_rules.rare_weight*100))+"% do padrão",tone:_rules.rare_weight>1?1:0}
        ];
        if (_kind=="fertile") array_push(_tip_lines,{label:"Ilha inicial mista; geração mais rápida.",tone:1});
        if (_kind=="highlands") array_push(_tip_lines,{label:"Ilha inicial mista; reservas minerais maiores.",tone:1});
        if (_kind=="standard") array_push(_tip_lines,{label:"Sem bônus ou penalidades.",tone:0});
        if (_kind=="stone") array_push(_tip_lines,{label:"Jazida após 2 gerações comuns, se houver vaga.",tone:1});
    } else if (_tip_button.enabled && string_pos("economy_",_tip_id)==1) {
        var _kind=string_delete(_tip_id,1,8);
        var _tax=scr_economy_rules(_kind);
        _tip_title=_kind=="free" ? "Leve" : (_kind=="industry" ? "Industrial — difícil" : "Clássico");
        {
            _tip_lines=[
                {label:"Imposto inicial: "+string(_tax.base)+" moedas",tone:_kind=="industry"?-1:0},
                {label:"Crescimento inicial: +"+string(round((_tax.growth-1)*100))+"% ao dia",tone:_kind=="industry"?-1:0},
                {label:"Depois de "+string(_tax.percent_limit)+": +"+string(_tax.step_a)+" moedas/dia",tone:_kind=="industry"?-1:0},
                {label:"Depois de "+string(_tax.step_a_limit)+": +"+string(_tax.step_b)+" moedas/dia",tone:_kind=="industry"?-1:0},
                {label:"Falhar no pagamento encerra a partida.",tone:0}
            ];
        }
    }
    if (array_length(_tip_lines)>0) {
        var _tw=375;
        var _th=48+array_length(_tip_lines)*24;
        var _tx=clamp(_tip_island?_tip_button.x+_tip_button.w+12:_tip_button.x-_tw-12,12,max(12,gui_w-_tw-12));
        var _ty=clamp(_tip_button.y+_tip_button.h/2-_th/2,12,gui_h-_th-12);
        draw_set_color(make_color_rgb(17,26,35));
        draw_rectangle(_tx,_ty,_tx+_tw,_ty+_th,false);
        draw_set_color(make_color_rgb(112,143,163));
        draw_rectangle(_tx,_ty,_tx+_tw,_ty+_th,true);
        draw_set_halign(fa_left);
        draw_set_valign(fa_middle);
        draw_set_color(c_white);
        draw_text_transformed(_tx+14,_ty+20,_tip_title,1,1,0);
        for (var _i=0;_i<array_length(_tip_lines);_i++) {
            var _line=_tip_lines[_i];
            draw_set_color(_line.tone>0?make_color_rgb(127,222,159):(_line.tone<0?make_color_rgb(238,145,134):c_white));
            var _fit=min(0.82,(_tw-28)/max(1,string_width(_line.label)));
            draw_text_transformed(_tx+14,_ty+48+_i*24,_line.label,_fit,_fit,0);
        }
        draw_set_color(c_white);
        draw_set_halign(fa_center);
    }
}

// Botão temporário para voltar à resolução padrão, no meio da janela
if (revert_timer > 0) {
    draw_set_color(c_black);
    draw_set_alpha(0.65);
    draw_rectangle(0, 0, gui_w, gui_h, false);
    draw_set_alpha(1);
    var seconds_left = ceil(revert_timer / game_get_speed(gamespeed_fps));
    draw_set_color(make_color_rgb(35, 60, 90));
    draw_rectangle(revert_x, revert_y, revert_x + revert_w, revert_y + revert_h, false);
    draw_set_color(c_white);
    draw_rectangle(revert_x, revert_y, revert_x + revert_w, revert_y + revert_h, true);
    draw_text_transformed(revert_x + revert_w / 2, revert_y + revert_h / 2, "Voltar à resolução padrão (" + string(seconds_left) + ")", 1.25, 1.25, 0);
}

// Restaura o estado do desenho
matrix_set(matrix_world, matrix_build_identity());
draw_set_alpha(1);
draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);

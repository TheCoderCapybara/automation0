// Leitura com liberação do buffer mesmo quando a leitura falha.
function json_file_read_text(_path) {
    if (!file_exists(_path)) return undefined;
    var _json_buffer = -1;
    var _json_text = undefined;
    // Limite de 32 MiB antes de alocar o buffer de leitura.
    var _handle=-1;
    var _size=0;
    try {
        _handle=file_bin_open(_path,0);
        if (_handle>=0) _size=file_bin_size(_handle);
    } catch (_size_error) { _size=-1; }
    if (_handle>=0) file_bin_close(_handle);
    if (_size<=0 || _size>33554432) return undefined;
    try {
        _json_buffer = buffer_load(_path);
        if (_json_buffer >= 0) _json_text = buffer_read(_json_buffer,buffer_string);
    } catch (_json_error) {
        _json_text = undefined;
    }
    if (_json_buffer >= 0 && buffer_exists(_json_buffer)) buffer_delete(_json_buffer);
    return _json_text;
}

function json_file_exists(_path) {
    return file_exists(_path) || file_exists(_path+".bak");
}

function json_file_read(_path) {
    // Se o principal existe mas está corrompido, ainda tenta recuperar a cópia.
    var _data=json_file_read_exact(_path);
    if (_data!=undefined) return _data;
    return json_file_read_exact(_path+".bak");
}

function json_file_read_exact(_path) {
    var _json_text = json_file_read_text(_path);
    if (!is_string(_json_text)) return undefined;
    try {
        var _parsed = json_parse(_json_text);
        if (is_struct(_parsed)) return _parsed;
    } catch (_json_error) {
        return undefined;
    }
    return undefined;
}

// Grava e verifica um temporário antes de tocar no arquivo principal.
// Conserva a versão anterior em .bak; não usa sobrescrita de destino por rename.
function json_file_write(_path,_data,_preserve_backup=false) {
    var _temp = _path+".tmp";
    var _backup = _path+".bak";
    var _json_buffer = -1;
    var _ok = false;
    var _installed = false;
    try {
        var _json_text = json_stringify(_data);
        if (string_byte_length(_json_text)>=33554432) return false;
        if (file_exists(_temp)) file_delete(_temp);
        _json_buffer = buffer_create(string_byte_length(_json_text)+1,buffer_fixed,1);
        buffer_write(_json_buffer,buffer_string,_json_text);
        buffer_save(_json_buffer,_temp);
        buffer_delete(_json_buffer);
        _json_buffer = -1;

        if (json_file_read_text(_temp) == _json_text) {
            if (file_exists(_path)) {
                // Configurações e perfil também conservam um backup legível se o principal estiver corrompido.
                var _keep_backup=_preserve_backup || (file_exists(_backup) && json_file_read_exact(_path)==undefined && json_file_read_exact(_backup)!=undefined);
                if (_keep_backup && file_exists(_backup)) {
                    // Só o principal inválido é removido; conserva a última cópia válida.
                    file_delete(_path);
                } else {
                    if (file_exists(_backup)) file_delete(_backup);
                    if (!file_exists(_backup)) file_rename(_path,_backup);
                }
            }
            if (!file_exists(_path)) {
                file_rename(_temp,_path);
                _installed = file_exists(_path);
                _ok = _installed && json_file_read_text(_path) == _json_text;
            }
        }
    } catch (_json_error) {
        _ok = false;
    }
    if (_json_buffer >= 0 && buffer_exists(_json_buffer)) buffer_delete(_json_buffer);
    if (!_ok && _installed && file_exists(_backup)) {
        // Só remove o destino recém-instalado; nunca remove a versão anterior.
        file_delete(_path);
    }
    if (!_ok && !file_exists(_path) && file_exists(_backup)) file_rename(_backup,_path);
    if (file_exists(_temp)) file_delete(_temp);
    return _ok;
}

// Apaga principal e cópia de recuperação, sem ressuscitar um mundo excluído.
function json_file_delete(_path) {
    var _backup = _path+".bak";
    var _temp = _path+".tmp";
    if (file_exists(_backup)) file_delete(_backup);
    if (file_exists(_temp)) file_delete(_temp);
    if (file_exists(_backup) || file_exists(_temp)) return false;
    if (file_exists(_path)) file_delete(_path);
    return !json_file_exists(_path);
}
// Perfil de teste opt-in, separado dos mundos e da carreira do jogador.
function json_file_profile_path(_name) {
    if (!variable_global_exists("a0_save_test_prefix")) {
        var _prefix = "";
        var _option = "--a0-test-save-dir=";
        for (var _i=1; _i<=parameter_count(); _i++) {
            var _arg = parameter_string(_i);
            if (string_copy(_arg,1,string_length(_option)) != _option) continue;
            var _profile = string_delete(_arg,1,string_length(_option));
            if (string_length(_profile)<1 || string_length(_profile)>32) throw "Perfil de teste inválido";
            for (var _j=1; _j<=string_length(_profile); _j++) {
                var _char = string_char_at(_profile,_j);
                if (string_pos(_char,"abcdefghijklmnopqrstuvwxyz0123456789-") == 0) throw "Perfil de teste inválido";
            }
            var _directory = "a0-test-" + _profile;
            if (!directory_exists(_directory)) directory_create(_directory);
            if (!directory_exists(_directory)) throw "Não foi possível criar a pasta de teste";
            _prefix = _directory + "/";
            break;
        }
        global.a0_save_test_prefix = _prefix;
    }
    return global.a0_save_test_prefix + _name;
}

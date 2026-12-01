// Leitura com liberação do buffer mesmo quando a leitura falha.
function json_file_read_text(_path) {
    if (!file_exists(_path)) return undefined;
    var _json_buffer = -1;
    var _json_text = undefined;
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
    // Recupera apenas uma troca interrompida. Arquivo principal inválido
    // continua inválido, para não mascarar corrupção ou reverter progresso.
    var _read_path = file_exists(_path) ? _path : _path+".bak";
    var _json_text = json_file_read_text(_read_path);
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
function json_file_write(_path,_data) {
    var _temp = _path+".tmp";
    var _backup = _path+".bak";
    var _json_buffer = -1;
    var _ok = false;
    var _installed = false;
    try {
        var _json_text = json_stringify(_data);
        if (file_exists(_temp)) file_delete(_temp);
        _json_buffer = buffer_create(string_byte_length(_json_text)+1,buffer_fixed,1);
        buffer_write(_json_buffer,buffer_string,_json_text);
        buffer_save(_json_buffer,_temp);
        buffer_delete(_json_buffer);
        _json_buffer = -1;

        if (json_file_read_text(_temp) == _json_text) {
            if (file_exists(_path)) {
                if (file_exists(_backup)) file_delete(_backup);
                if (!file_exists(_backup)) file_rename(_path,_backup);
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

if (is_struct(lab_movement)) {
    lab_movement.response(async_load);
    exit;
}

// Responde somente à requisição explícita do diagnóstico local.
if (net_probe_stage == 0 || async_load[? "id"] != net_probe_request) exit;
var _status = async_load[? "status"];
if (_status == 1) exit;
if (_status != 0 || !ds_map_exists(async_load, "http_status") || async_load[? "http_status"] != 200 || !ds_map_exists(async_load, "result")) {
    net_probe_finish(false);
    exit;
}
try {
    var _reply = json_parse(async_load[? "result"]);
    if (!is_struct(_reply) || !variable_struct_exists(_reply, "value") || _reply.value != net_probe_expected) {
        net_probe_finish(false);
        exit;
    }
} catch (_error) {
    net_probe_finish(false);
    exit;
}
if (net_probe_stage == 1) net_probe_send(2);
else net_probe_finish(true);

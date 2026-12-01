// Distribui excedentes solares somente após os Steps das máquinas.
if (state == "playing" && array_length(pending_upgrades) == 0) charge_batteries();

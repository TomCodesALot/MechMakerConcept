audio_master_gain(0.0);
try {
    var _log_f = file_text_open_append("boot_log.txt");
    if (_log_f != -1) {
        file_text_write_string(_log_f, "[BOOT] rm_init RoomCreationCode started!\n");
        file_text_close(_log_f);
    }
} catch (_log_ex) {
    show_debug_message("[rm_init] boot_log.txt write skipped: " + string(_log_ex));
}
/// @description rm_init Room Creation Code
// Bootstrap core manager singletons and transition to rm_hq_terminal

show_debug_message("[rm_init] ========================================");
show_debug_message("[rm_init] Initializing PMC Engine Core Architecture");
show_debug_message("[rm_init] ========================================");

// 1. Instantiate persistent obj_GameManager if not already created
if (!instance_exists(obj_GameManager)) {
    instance_create_depth(0, 0, 0, obj_GameManager);
    show_debug_message("[rm_init] Created obj_GameManager");
}

// 2. Instantiate persistent obj_FactionManager if not already created
if (!instance_exists(obj_FactionManager)) {
    instance_create_depth(0, 0, 0, obj_FactionManager);
    show_debug_message("[rm_init] Created obj_FactionManager");
}

// 3. Instantiate persistent obj_BlueprintManager if not already created
if (!instance_exists(obj_BlueprintManager)) {
    instance_create_depth(0, 0, 0, obj_BlueprintManager);
    show_debug_message("[rm_init] Created obj_BlueprintManager");
}

// 4. Instantiate persistent obj_NemesisManager if not already created
if (!instance_exists(obj_NemesisManager)) {
    instance_create_depth(0, 0, 0, obj_NemesisManager);
    show_debug_message("[rm_init] Created obj_NemesisManager");
}

// 4b. Instantiate persistent obj_AudioManager if not already created
if (!instance_exists(obj_AudioManager)) {
    instance_create_depth(0, 0, 0, obj_AudioManager);
    show_debug_message("[rm_init] Created obj_AudioManager");
}


// 4c. Instantiate persistent obj_DebugManager if not already created
if (!instance_exists(obj_DebugManager)) {
    instance_create_depth(0, 0, -9999, obj_DebugManager);
    show_debug_message("[rm_init] Created obj_DebugManager");
}

// 5. Synchronize pilot hiring market between obj_GameManager and obj_NemesisManager
if (instance_exists(obj_GameManager)) {
    var _gm = instance_find(obj_GameManager, 0);
    if (_gm != noone && variable_instance_exists(_gm, "populate_market_from_nemesis")) {
        _gm.populate_market_from_nemesis();
    }
}

show_debug_message("[rm_init] Core managers initialized. Transitioning to rm_hq_terminal...");
room_goto(rm_hq_terminal);

try {
    var _log_f2 = file_text_open_append("boot_log.txt");
    if (_log_f2 != -1) {
        file_text_write_string(_log_f2, "[BOOT] rm_init finished, room_goto(rm_hq_terminal) called!\n");
        file_text_close(_log_f2);
    }
} catch (_log_ex2) {
    show_debug_message("[rm_init] boot_log.txt close write skipped: " + string(_log_ex2));
}

/// @description obj_AudioManager Create Event
// Central audio director managing BGM streaming, crossfading, pitch variation, and SFX volume channels
// Follows Lead Audio Engineer & Lead Composer rules: mechanical Foley, tactical soundscapes, and memory streaming

// Audio Channels & Master State (Stage 5 Mix: BGM sits under punchy mecha Foley & SRW stingers)
master_volume = 1.0;
bgm_volume = 0.48;
sfx_volume = 0.85;

// User Requirement: Default the game as muted on fresh first boot
master_muted = true;
bgm_muted = false;
sfx_muted = false;

/// @function save_audio_prefs()
save_audio_prefs = function() {
    try {
        var _f = file_text_open_write("audio_prefs.json");
        if (_f != -1) {
            file_text_write_string(_f, json_stringify({
                master_volume: master_volume,
                bgm_volume: bgm_volume,
                sfx_volume: sfx_volume,
                master_muted: master_muted,
                bgm_muted: bgm_muted,
                sfx_muted: sfx_muted
            }));
            file_text_close(_f);
        }
    } catch (_err) {
        show_debug_message("Audio prefs save warning: " + string(_err));
    }
};

/// @function load_audio_prefs()
load_audio_prefs = function() {
    try {
        if (file_exists("audio_prefs.json")) {
            var _f = file_text_open_read("audio_prefs.json");
            if (_f != -1) {
                var _raw = file_text_read_string(_f);
                file_text_close(_f);
                var _d = json_parse(_raw);
                if (is_struct(_d)) {
                    if (variable_struct_exists(_d, "master_volume")) master_volume = clamp(_d.master_volume, 0.0, 1.0);
                    if (variable_struct_exists(_d, "bgm_volume")) bgm_volume = clamp(_d.bgm_volume, 0.0, 1.0);
                    if (variable_struct_exists(_d, "sfx_volume")) sfx_volume = clamp(_d.sfx_volume, 0.0, 1.0);
                    if (variable_struct_exists(_d, "master_muted")) master_muted = _d.master_muted;
                    if (variable_struct_exists(_d, "bgm_muted")) bgm_muted = _d.bgm_muted;
                    if (variable_struct_exists(_d, "sfx_muted")) sfx_muted = _d.sfx_muted;
                }
            }
        }
    } catch (_err) {
        show_debug_message("Audio prefs load warning: " + string(_err));
    }
};

load_audio_prefs();

// Apply initial master audio gain on boot
audio_master_gain(master_muted ? 0.0 : master_volume);
audio_stop_all();

// BGM State Machine
current_bgm_asset = noone;
current_bgm_inst = noone;
current_bgm_loop = true;
target_bgm_asset = noone;
target_bgm_loop = true;
target_bgm_fade_ms = 800;

fade_state = 0; // 0: IDLE, 1: FADING_OUT, 2: FADING_IN
fade_timer = 0;
fade_duration_steps = 45; // ~0.75s at 60 FPS
fade_start_vol = 0.0;
fade_target_vol = 0.0;

// Sound cooldown / pitch history to prevent audio fatigue (Lead Audio Engineer rule)
last_played_times = {};

// Dynamic BGM Sidechain Ducking (SRW Cut-Ins & Critical Hits)
duck_timer = 0;
duck_factor = 1.0;

/// @function duck_bgm(_factor, _hold_steps)
duck_bgm = function(_factor = 0.40, _hold_steps = 45) {
    duck_factor = clamp(_factor, 0.15, 1.0);
    duck_timer = max(duck_timer, _hold_steps);
    if (!master_muted && !bgm_muted && current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
        audio_sound_gain(current_bgm_inst, bgm_volume * duck_factor, 60);
    }
};

/// @function set_muted(_mute)
set_muted = function(_mute) {
    master_muted = _mute;
    if (master_muted) {
        audio_master_gain(0.0);
        fade_target_vol = 0.0;
        if (current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
            audio_sound_gain(current_bgm_inst, 0.0, 0);
        }
    } else {
        audio_master_gain(master_volume);
        var _bgm_vol = bgm_muted ? 0.0 : bgm_volume;
        if (fade_state == 2) {
            fade_target_vol = _bgm_vol;
        }
        if (current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
            audio_sound_gain(current_bgm_inst, _bgm_vol, 200);
        }
    }
    save_audio_prefs();
    return master_muted;
};

/// @function toggle_mute()
toggle_mute = function() {
    return set_muted(!master_muted);
};

/// @function set_master_volume(_vol)
set_master_volume = function(_vol) {
    master_volume = clamp(_vol, 0.0, 1.0);
    if (!master_muted) {
        audio_master_gain(master_volume);
    }
    save_audio_prefs();
};

/// @function set_bgm_volume(_vol)
set_bgm_volume = function(_vol) {
    bgm_volume = clamp(_vol, 0.0, 1.0);
    if (fade_state == 2) {
        fade_target_vol = (master_muted || bgm_muted) ? 0.0 : bgm_volume;
    }
    if (!master_muted && !bgm_muted && current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
        audio_sound_gain(current_bgm_inst, bgm_volume, 100);
    }
    save_audio_prefs();
};

/// @function set_sfx_volume(_vol)
set_sfx_volume = function(_vol) {
    sfx_volume = clamp(_vol, 0.0, 1.0);
    save_audio_prefs();
};

/// @function set_bgm_muted(_mute)
set_bgm_muted = function(_mute) {
    bgm_muted = _mute;
    var _bgm_vol = (master_muted || bgm_muted) ? 0.0 : bgm_volume;
    if (fade_state == 2) {
        fade_target_vol = _bgm_vol;
    }
    if (current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
        audio_sound_gain(current_bgm_inst, _bgm_vol, 150);
    }
    save_audio_prefs();
};

/// @function set_sfx_muted(_mute)
set_sfx_muted = function(_mute) {
    sfx_muted = _mute;
    save_audio_prefs();
};

/// @function play_bgm(_asset, _fade_ms, _loop)
play_bgm = function(_asset, _fade_ms = 800, _loop = true) {
    if (!audio_exists(_asset)) return;
    if (current_bgm_asset == _asset && current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
        if (fade_state != 1 && current_bgm_loop == _loop) {
            return; // Already playing this track
        }
        if (fade_state == 1 && current_bgm_loop == _loop) {
            fade_state = 2;
            fade_timer = 0;
            target_bgm_asset = _asset;
            target_bgm_loop = _loop;
            target_bgm_fade_ms = max(100, _fade_ms);
            fade_duration_steps = max(6, floor((_fade_ms / 1000.0) * game_get_speed(gamespeed_fps)));
            fade_start_vol = audio_sound_get_gain(current_bgm_inst);
            fade_target_vol = (master_muted || bgm_muted) ? 0.0 : bgm_volume;
            return;
        }
    }
    target_bgm_asset = _asset;
    target_bgm_loop = _loop;
    target_bgm_fade_ms = max(100, _fade_ms);
    fade_duration_steps = max(6, floor((_fade_ms / 1000.0) * game_get_speed(gamespeed_fps)));
    
    if (current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
        fade_state = 1; // Fade out old track first
        fade_timer = 0;
        fade_start_vol = audio_sound_get_gain(current_bgm_inst);
        fade_target_vol = 0.0;
    } else {
        // Start track immediately with fade in
        fade_state = 2;
        fade_timer = 0;
        current_bgm_asset = target_bgm_asset;
        current_bgm_loop = target_bgm_loop;
        current_bgm_inst = audio_play_sound(current_bgm_asset, 10, target_bgm_loop);
        if (current_bgm_inst != noone) {
            audio_sound_gain(current_bgm_inst, 0.0, 0);
        }
        fade_start_vol = 0.0;
        fade_target_vol = (master_muted || bgm_muted) ? 0.0 : bgm_volume;
    }
};

/// @function stop_bgm(_fade_ms)
stop_bgm = function(_fade_ms = 600) {
    if (current_bgm_inst == noone || !audio_is_playing(current_bgm_inst)) return;
    target_bgm_asset = noone;
    target_bgm_fade_ms = _fade_ms;
    fade_duration_steps = max(6, floor((_fade_ms / 1000.0) * game_get_speed(gamespeed_fps)));
    fade_state = 1;
    fade_timer = 0;
    fade_start_vol = audio_sound_get_gain(current_bgm_inst);
    fade_target_vol = 0.0;
};

/// @function play_sfx(_asset, _vol_scale, _pitch_var, _pitch_base)
play_sfx = function(_asset, _vol_scale = 1.0, _pitch_var = 0.0, _pitch_base = 1.0) {
    if (master_muted || sfx_muted) return noone;
    if (!audio_exists(_asset)) return noone;
    
    var _key = audio_get_name(_asset);
    var _now = current_time;
    // Debounce identical sound triggers within 25ms to avoid ear clipping
    if (variable_struct_exists(last_played_times, _key)) {
        if (_now - variable_struct_get(last_played_times, _key) < 25) {
            return noone;
        }
    }
    variable_struct_set(last_played_times, _key, _now);
    
    // Pitch randomization around _pitch_base (+/- _pitch_var)
    var _pitch = clamp(_pitch_base, 0.4, 2.0);
    if (_pitch_var > 0.0) {
        _pitch = clamp(_pitch + random_range(-_pitch_var, _pitch_var), 0.35, 2.2);
    }
    
    var _gain = clamp(_vol_scale * sfx_volume, 0.0, 1.0);
    var _inst = audio_play_sound(_asset, 5, false);
    if (_inst != noone) {
        audio_sound_pitch(_inst, _pitch);
        audio_sound_gain(_inst, _gain, 0);
    }
    return _inst;
};

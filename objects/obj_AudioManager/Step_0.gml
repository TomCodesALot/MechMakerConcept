if (master_muted) audio_master_gain(0.0);

// Smooth BGM Sidechain Duck Recovery
if (duck_timer > 0) {
    duck_timer--;
    if (duck_timer == 0) {
        duck_factor = 1.0;
        if (!master_muted && !bgm_muted && fade_state == 0 && current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
            audio_sound_gain(current_bgm_inst, bgm_volume, 350);
        }
    }
}
/// @description obj_AudioManager Step Event
// Smooth crossfading logic for background music

if (fade_state == 1) {
    // Fading OUT current track
    fade_timer += 1;
    var _progress = clamp(fade_timer / fade_duration_steps, 0.0, 1.0);
    var _cur_vol = lerp(fade_start_vol, fade_target_vol, _progress);
    
    if (current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
        audio_sound_gain(current_bgm_inst, _cur_vol, 0);
    }
    
    if (_progress >= 1.0) {
        if (current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
            audio_stop_sound(current_bgm_inst);
        }
        current_bgm_inst = noone;
        current_bgm_asset = noone;
        
        if (target_bgm_asset != noone && audio_exists(target_bgm_asset)) {
            // Transition to fade in
            fade_state = 2;
            fade_timer = 0;
            current_bgm_asset = target_bgm_asset;
            current_bgm_loop = target_bgm_loop;
            bgm_last_track_pos = -1.0;
            bgm_stall_steps = 0;
            current_bgm_inst = audio_play_sound(current_bgm_asset, 10, target_bgm_loop);
            if (current_bgm_inst != noone) {
                if (target_bgm_loop) audio_sound_loop(current_bgm_inst, true);
                audio_sound_gain(current_bgm_inst, 0.0, 0);
            }
            fade_start_vol = 0.0;
            fade_target_vol = (master_muted || bgm_muted) ? 0.0 : bgm_volume;
        } else {
            fade_state = 0; // IDLE
            duck_factor = 1.0;
            duck_timer = 0;
        }
    }
} else if (fade_state == 2) {
    // Fading IN new track (live target so unmuting mid-fade works cleanly)
    fade_timer += 1;
    var _progress = clamp(fade_timer / fade_duration_steps, 0.0, 1.0);
    fade_target_vol = (master_muted || bgm_muted) ? 0.0 : bgm_volume;
    var _cur_vol = lerp(fade_start_vol, fade_target_vol, _progress);
    
    if (current_bgm_inst != noone && audio_is_playing(current_bgm_inst)) {
        audio_sound_gain(current_bgm_inst, _cur_vol, 0);
    }
    
    if (_progress >= 1.0) {
        fade_state = 0; // Finished transition
    }
}

// Natural completion cleanup for one-shot (non-looping) BGM tracks & Watchdog for streamed looping BGM (A-083)
if (fade_state == 0 && current_bgm_inst != noone && !target_bgm_loop && !audio_is_playing(current_bgm_inst)) {
    current_bgm_inst = noone;
    current_bgm_asset = noone;
    duck_factor = 1.0;
    duck_timer = 0;
} else if (fade_state == 0 && current_bgm_loop && current_bgm_asset != noone && audio_exists(current_bgm_asset)) {
    if (current_bgm_inst == noone || !audio_is_playing(current_bgm_inst)) {
        current_bgm_inst = audio_play_sound(current_bgm_asset, 10, true);
        if (current_bgm_inst != noone) {
            audio_sound_loop(current_bgm_inst, true);
            var _wd_vol = (master_muted || bgm_muted) ? 0.0 : (bgm_volume * duck_factor);
            audio_sound_gain(current_bgm_inst, _wd_vol, 0);
        }
        bgm_last_track_pos = -1.0;
        bgm_stall_steps = 0;
    } else {
        // Proton/Windows OpenAL streamed OGG EOF-stall wraparound (A-218)
        var _t_len = audio_sound_length(current_bgm_asset);
        var _t_pos = audio_sound_get_track_position(current_bgm_inst);
        if (_t_len > 0.5 && _t_pos >= 0) {
            if (_t_pos >= _t_len - 0.25 && abs(_t_pos - bgm_last_track_pos) < 0.005) {
                bgm_stall_steps += 1;
            } else {
                bgm_stall_steps = 0;
            }
            bgm_last_track_pos = _t_pos;
            if (bgm_stall_steps >= 12) {
                audio_stop_sound(current_bgm_inst);
                current_bgm_inst = audio_play_sound(current_bgm_asset, 10, true);
                if (current_bgm_inst != noone) {
                    audio_sound_loop(current_bgm_inst, true);
                    var _st_vol = (master_muted || bgm_muted) ? 0.0 : (bgm_volume * duck_factor);
                    audio_sound_gain(current_bgm_inst, _st_vol, 0);
                }
                bgm_last_track_pos = -1.0;
                bgm_stall_steps = 0;
            }
        }
    }
}

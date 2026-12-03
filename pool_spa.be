# @name Pool & Spa Monitor
# @desc Live pool & spa heating/chiller display with animated pixel art
# @author Assistant
# @version 4.2

import json

class PoolSpaMonitor
    var pool_temp
    var pool_target
    var pool_pump
    var pool_heat
    var pool_chiller

    var spa_temp
    var spa_target
    var spa_pump
    var spa_heat

    # Interactive bubble burst overlay (buttons never change displayed data)
    var bubble_start_ms
    var bubble_side
    var bubble_seed

    # Built-in 3x5 bitmap font for crisp two-line display on 8-pixel panels
    var font3x5

    def init()
        self.pool_temp = 62
        self.pool_target = 86
        self.pool_pump = false
        self.pool_heat = false
        self.pool_chiller = false

        self.spa_temp = 98
        self.spa_target = 100
        self.spa_pump = false
        self.spa_heat = false

        self.bubble_start_ms = 0
        self.bubble_side = 0
        self.bubble_seed = 0

        # Bitmaps for 0-9, degree, arrow, dash, space, letters C, H, I, L, O, N (3 columns x 5 rows)
        self.font3x5 = {
            '0': [0x1F, 0x11, 0x1F],
            '1': [0x00, 0x1F, 0x00],
            '2': [0x1D, 0x15, 0x17],
            '3': [0x15, 0x15, 0x1F],
            '4': [0x07, 0x04, 0x1F],
            '5': [0x17, 0x15, 0x1D],
            '6': [0x1F, 0x15, 0x1D],
            '7': [0x01, 0x01, 0x1F],
            '8': [0x1F, 0x15, 0x1F],
            '9': [0x17, 0x15, 0x1F],
            '°': [0x03, 0x03, 0x00],
            '-': [0x04, 0x04, 0x04],
            '>': [0x11, 0x0A, 0x04],
            ' ': [0x00, 0x00, 0x00],
            'C': [0x1F, 0x11, 0x11],
            'H': [0x1F, 0x04, 0x1F],
            'I': [0x00, 0x1F, 0x00],
            'L': [0x1F, 0x10, 0x10],
            'O': [0x1F, 0x11, 0x1F],
            'N': [0x1F, 0x06, 0x1F]
        }
    end

    def setup()
        mqtt.subscribe("awtrix/pool_spa", def (topic, payload)
            var data = json.load(payload)
            if data == nil || !isinstance(data, map) return end

            if data.find("pool") != nil self.pool_temp = int(data["pool"]) end
            if data.find("pool_target") != nil self.pool_target = int(data["pool_target"]) end
            if data.find("pool_pump") != nil self.pool_pump = bool(data["pool_pump"]) end
            if data.find("pool_heat") != nil self.pool_heat = bool(data["pool_heat"]) end
            if data.find("pool_chiller") != nil self.pool_chiller = bool(data["pool_chiller"]) end

            if data.find("spa") != nil self.spa_temp = int(data["spa"]) end
            if data.find("spa_target") != nil self.spa_target = int(data["spa_target"]) end
            if data.find("spa_pump") != nil self.spa_pump = bool(data["spa_pump"]) end
            if data.find("spa_heat") != nil self.spa_heat = bool(data["spa_heat"]) end
        end)
    end

    # Only show in app rotation when a heater or chiller is active
    def should_show()
        return self.spa_heat || self.pool_heat || self.pool_chiller
    end

    def px(x, y, col)
        if x >= 0 && x < width() && y >= 0 && y < height()
            pixel(x, y, col)
        end
    end

    # Helper to draw a string with 3x5 pixel font at (x, y)
    def draw_tiny(x, y, s, col)
        var cur_x = x
        for i: 0 .. (size(s) - 1)
            var ch = s[i]
            var glyph = self.font3x5.find(ch)
            if glyph != nil
                for col_idx: 0 .. 2
                    var col_bits = glyph[col_idx]
                    for row_idx: 0 .. 4
                        if (col_bits & (1 << row_idx)) != 0
                            self.px(cur_x + col_idx, y + row_idx, col)
                        end
                    end
                end
                cur_x += 4 # 3 pixels width + 1 pixel spacing
            else
                cur_x += 2
            end
        end
        return cur_x
    end

    def duration()
        if self.bubble_start_ms > 0
            return 20000
        end
        return 12000
    end

    def on_button(btn)
        if btn == "left"
            self.bubble_start_ms = now_ms()
            self.bubble_side = -1
            self.bubble_seed += 1
            return true
        elif btn == "select"
            self.bubble_start_ms = now_ms()
            self.bubble_side = 0
            self.bubble_seed += 1
            return true
        elif btn == "right"
            self.bubble_start_ms = now_ms()
            self.bubble_side = 1
            self.bubble_seed += 1
            return true
        end
        return false
    end

    # Interactive rising bubble burst overlay (keeps live data intact)
    def draw_bubbles(t, is_chilling)
        if self.bubble_start_ms == 0 return end
        var dt = t - self.bubble_start_ms
        if dt < 0 || dt >= 2200
            self.bubble_start_ms = 0
            return
        end

        var w = width()
        var h = height()
        var count = (h >= 16) ? 9 : 5
        var col_hi  = 0xFFFFFF
        var col_mid = is_chilling ? 0x66EEFF : 0x33DDFF
        var col_rim = is_chilling ? 0x0088CC : 0x00AADD

        var x_min = 2
        var x_span = w - 4
        if self.bubble_side < 0
            x_min = 2
            x_span = (w / 2) - 3
        elif self.bubble_side > 0
            x_min = (w / 2) + 1
            x_span = (w / 2) - 3
        end
        if x_span < 4 x_span = 4 end

        for i : 0 .. (count - 1)
            var delay = i * 110
            if dt >= delay
                var age = dt - delay
                var life = 1200 + ((i * 137) % 450)
                if age < life
                    var bx = x_min + (((i * 19 + self.bubble_seed * 7) * 5) % x_span)
                    var wobble = (((age / 160) + i) % 3) - 1
                    bx += wobble
                    var by = (h - 1) - ((age * (h + 2)) / life)

                    if h >= 16 && (i % 3 == 0) && age < (life - 180)
                        # 2x2 shimmering bubble
                        self.px(bx,     by,     col_hi)
                        self.px(bx + 1, by,     col_mid)
                        self.px(bx,     by + 1, col_mid)
                        self.px(bx + 1, by + 1, col_rim)
                    else
                        # 1x1 bright rising bubble
                        var c = (age < life / 2) ? col_mid : col_hi
                        self.px(bx, by, c)
                    end
                end
            end
        end
    end

    # -----------------------------------------------------------------
    # ANIMATION & DECORATION HELPERS (52x16 TC002)
    # -----------------------------------------------------------------

    # Animated flickering flame (7x7) at (ox, oy)
    def draw_flame_large(ox, oy, t)
        var f = (t / 95) % 6
        var sway = ((t / 140) % 3) - 1 # -1, 0, +1

        var red    = 0xDD2200
        var orange = 0xFF6600
        var amber  = 0xFFAA00
        var yellow = 0xFFEE44
        var core   = 0xFFFFCC

        # Base of flame (y = oy+5..oy+6)
        rect_fill(ox + 1, oy + 5, 5, 1, orange)
        rect_fill(ox + 2, oy + 6, 3, 1, red)

        # Mid body (y = oy+3..oy+4)
        rect_fill(ox + 1, oy + 4, 5, 1, (f % 2 == 0) ? orange : amber)
        rect_fill(ox + 2, oy + 3, 3, 1, amber)

        # Hot glowing core
        rect_fill(ox + 2, oy + 4, 3, 2, yellow)
        self.px(ox + 3, oy + 5, core)

        # Swaying upper tongues (y = oy+1..oy+2)
        self.px(ox + 3 + sway, oy + 2, (f % 2 == 0) ? yellow : amber)
        self.px(ox + 3,        oy + 2, amber)
        self.px(ox + 3 + sway, oy + 1, orange)

        # Side flicker pixels
        if f == 0 || f == 3
            self.px(ox + 1, oy + 3, red)
        elif f == 2 || f == 5
            self.px(ox + 5, oy + 3, red)
        end

        # Occasional rising ember spark at y = oy
        if f == 1 || f == 4
            self.px(ox + 3 + sway, oy, 0xFF4400)
        end
    end

    # Rising steam wisps across top-right (for Spa/Pool heating & Ready)
    def draw_rising_steam(x_start, count, spacing, t, warm)
        var step = (t / 210) % 6
        var col_hi  = warm ? 0xFFCC66 : 0xAADDFF
        var col_mid = warm ? 0xAA5511 : 0x3377AA
        var col_dim = warm ? 0x442200 : 0x113355

        for i : 0 .. (count - 1)
            var base_x = x_start + i * spacing
            var p = (step + i * 2) % 6
            var y = 6 - p
            var wobble = (p == 2 || p == 3) ? 1 : 0
            if y >= 1 && y <= 6
                var c = (p <= 1) ? col_hi : ((p <= 3) ? col_mid : col_dim)
                self.px(base_x + wobble, y, c)
                if y + 1 <= 6
                    self.px(base_x, y + 1, col_dim)
                end
            end
        end
    end

    # Animated heating arrow (8px wide, rows y..y+4) pulsing left-to-right
    def draw_heat_arrow(ox, oy, t, ready)
        var step = (t / 170) % 4
        var dim_c = ready ? 0x663300 : 0x555555
        var lit_c = ready ? 0xFFCC33 : 0xFF8800
        var tip_c = ready ? 0xFFFF99 : 0xFFFFFF

        var c0 = (step == 0) ? lit_c : dim_c
        var c1 = (step == 1) ? lit_c : dim_c
        var c2 = (step == 2) ? lit_c : dim_c
        var ch = (step == 3) ? tip_c : lit_c

        self.px(ox,     oy + 2, c0)
        self.px(ox + 1, oy + 2, c0)
        self.px(ox + 2, oy + 2, c1)
        self.px(ox + 3, oy + 2, c1)
        self.px(ox + 4, oy + 2, c2)
        self.px(ox + 5, oy + 2, ch)

        # Arrowhead at ox+5..ox+7
        self.px(ox + 5, oy + 0, ch)
        self.px(ox + 6, oy + 1, ch)
        self.px(ox + 7, oy + 2, ch)
        self.px(ox + 6, oy + 3, ch)
        self.px(ox + 5, oy + 4, ch)
    end

    # Animated twinkling Ready sparkles in top-right (when cur >= target)
    def draw_ready_sparkles(t)
        var p = (t / 180) % 4
        var gold   = 0xFFBB22
        var bright = 0xFFFFCC
        var dim    = 0x663300

        var cx = 46
        var cy = 3
        self.px(cx, cy, bright)
        if p == 0 || p == 2
            self.px(cx - 1, cy, gold)
            self.px(cx + 1, cy, gold)
            self.px(cx, cy - 1, gold)
            self.px(cx, cy + 1, gold)
            self.px(cx - 2, cy, dim)
            self.px(cx + 2, cy, dim)
            self.px(cx, cy - 2, dim)
            self.px(cx, cy + 2, dim)
        else
            self.px(cx - 1, cy - 1, gold)
            self.px(cx + 1, cy - 1, gold)
            self.px(cx - 1, cy + 1, gold)
            self.px(cx + 1, cy + 1, gold)
            self.px(cx - 1, cy, bright)
            self.px(cx + 1, cy, bright)
            self.px(cx, cy - 1, bright)
            self.px(cx, cy + 1, bright)
        end

        self.px(39, 1, (p == 1) ? bright : dim)
        self.px(41, 5, (p == 3) ? gold   : dim)
        self.px(50, 6, (p == 0) ? gold   : dim)
    end

    # Subtle 1px animated shimmer bar along bottom row (y = 15)
    def draw_bottom_shimmer(t, col_base, col_hi)
        var w = width()
        var pos = (t / 70) % w
        for x : 0 .. (w - 1)
            var d = x - pos
            if d < 0 d = -d end
            if d <= 2
                self.px(x, 15, col_hi)
            elif (x % 2) == 0
                self.px(x, 15, col_base)
            end
        end
    end

    # Animated twinkling/rotating 9x9 Snowflake + falling frost at (cx, cy)
    def draw_snowflake_large(cx, cy, t)
        var phase = (t / 240) % 4
        var ice_hi  = 0xFFFFFF
        var ice_mid = 0x00E5FF
        var ice_dim = 0x0066AA

        self.px(cx, cy, ice_hi)

        # Cardinal arms (length 3)
        var c_arm = (phase == 0 || phase == 2) ? ice_mid : ice_hi
        for d : 1 .. 3
            self.px(cx - d, cy, c_arm)
            self.px(cx + d, cy, c_arm)
            self.px(cx, cy - d, c_arm)
            self.px(cx, cy + d, c_arm)
        end

        # Diagonal arms (length 2, alternating brightness for shimmer/spin feel)
        var d_arm = (phase == 1 || phase == 3) ? ice_hi : ice_dim
        for d : 1 .. 2
            self.px(cx - d, cy - d, d_arm)
            self.px(cx + d, cy - d, d_arm)
            self.px(cx - d, cy + d, d_arm)
            self.px(cx + d, cy + d, d_arm)
        end

        # Crystal tips
        if phase == 0 || phase == 2
            self.px(cx - 2, cy - 1, ice_dim)
            self.px(cx + 2, cy + 1, ice_dim)
            self.px(cx + 1, cy - 2, ice_dim)
            self.px(cx - 1, cy + 2, ice_dim)
        else
            self.px(cx - 2, cy + 1, ice_dim)
            self.px(cx + 2, cy - 1, ice_dim)
            self.px(cx - 1, cy - 2, ice_dim)
            self.px(cx + 1, cy + 2, ice_dim)
        end

        # Gently falling frost flakes below snowflake
        var fy1 = 10 + ((t / 300) % 5)
        var fy2 = 10 + (((t / 300) + 2) % 5)
        self.px(cx - 3, fy1, (fy1 < 14) ? ice_mid : ice_dim)
        self.px(cx + 2, fy2, (fy2 < 14) ? ice_hi  : ice_dim)
    end

    # -----------------------------------------------------------------
    # MAIN DRAW LOOP
    # -----------------------------------------------------------------

    def draw()
        clear()

        # Hidden in rotation via should_show(); keep blank if manually selected while idle
        if !self.should_show()
            return
        end

        var t = now_ms()
        var ORANGE = 0xFF7700
        var CYAN   = 0x00E5FF
        var WHITE  = 0xFFFFFF

        # Priority: Spa heating > Pool heating > Pool chilling
        var is_spa = self.spa_heat
        var is_heating = self.spa_heat || self.pool_heat
        var is_chilling = !is_heating && self.pool_chiller

        var name = is_spa ? "Spa:" : "Pool:"
        var cur_temp = is_spa ? self.spa_temp : self.pool_temp
        var target_temp = is_spa ? self.spa_target : self.pool_target
        var is_ready = is_heating && cur_temp >= target_temp

        # Current temperature is WHITE unless heating and reached target temp (then turns ORANGE)
        var cur_color = is_ready ? ORANGE : WHITE

        # -------------------------------------------------------------
        # Case A: TALL DISPLAY (TC002, 52x16)
        # -------------------------------------------------------------
        if height() >= 16
            if is_chilling
                # Chiller is ON: Line 1 = "Pool: [cur]°", Line 2 = "Chiller On" (cyan) + Snowflake
                text(1, 6, "Pool: " + str(cur_temp) + "°", WHITE)
                text(1, 14, "Chiller On", CYAN)
                self.draw_snowflake_large(46, 5, t)
                self.draw_bottom_shimmer(t, 0x003355, 0x00E5FF)

            elif is_heating
                # Heater is ON: Line 1 = "Pool:" / "Spa:" + Steam/Flame (or Ready Sparkles)
                text(1, 6, name, WHITE)

                if is_ready
                    self.draw_rising_steam(24, 3, 5, t, true)
                    self.draw_ready_sparkles(t)
                    self.draw_bottom_shimmer(t, 0x442200, 0xFFBB33)
                else
                    if is_spa
                        self.draw_rising_steam(23, 3, 6, t, false)
                    else
                        self.draw_rising_steam(26, 2, 7, t, true)
                    end
                    self.draw_flame_large(44, 0, t)
                    self.draw_bottom_shimmer(t, 0x331100, 0xFF6600)
                end

                # Line 2: "[cur]° -> [target]°" with animated flowing arrow
                var s_cur = str(cur_temp) + "°"
                var s_tgt = str(target_temp) + "°"
                var x1 = 1
                text(x1, 14, s_cur, cur_color)

                var w_cur = text_ink_width(s_cur)
                var ax = x1 + w_cur + 2
                self.draw_heat_arrow(ax, 9, t, is_ready)

                var x3 = ax + 10
                text(x3, 14, s_tgt, ORANGE)
            end
            self.draw_bubbles(t, is_chilling)
            return
        end

        # -------------------------------------------------------------
        # Case B: STANDARD MATRIX DISPLAY (32x8)
        # -------------------------------------------------------------
        if is_chilling
            text(1, 3, "P:" + str(cur_temp) + "°", WHITE)
            self.draw_tiny(1, 3, "CHILL ON", CYAN)
            # Twinkling 3x3 mini snowflake at top-right
            var sf = (t / 240) % 2
            self.px(30, 1, WHITE)
            self.px(29, 1, sf == 0 ? CYAN : 0x0066AA)
            self.px(31, 1, sf == 0 ? CYAN : 0x0066AA)
            self.px(30, 0, sf == 1 ? CYAN : 0x0066AA)
            self.px(30, 2, sf == 1 ? CYAN : 0x0066AA)

        elif is_heating
            text(1, 3, is_spa ? "SPA" : "POOL", WHITE)
            # Mini animated flame (or ready sparkle) at top-right
            var fl = (t / 120) % 3
            if is_ready
                self.px(30, 1, 0xFFFFCC)
                self.px(29, 1, fl == 0 ? ORANGE : 0x663300)
                self.px(31, 1, fl == 1 ? ORANGE : 0x663300)
                self.px(30, 0, fl == 2 ? 0xFFCC33 : 0x663300)
            else
                self.px(30, 2, 0xFFFF88)
                self.px(30, 1, ORANGE)
                self.px(29 + fl, 0, 0xFF3300)
            end

            # Bottom row (rows 3-7): 3x5 font "[cur]°->[target]°"
            var nx = self.draw_tiny(1, 3, str(cur_temp) + "°", cur_color)
            nx = self.draw_tiny(nx, 3, "->", (fl == 0) ? ORANGE : WHITE)
            self.draw_tiny(nx, 3, str(target_temp) + "°", ORANGE)
        end
        self.draw_bubbles(t, is_chilling)
    end
end

return PoolSpaMonitor()

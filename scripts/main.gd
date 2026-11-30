extends Node2D

const SAVE_PATH := "user://world_hockey_save.json"
const W := 720.0
const H := 1280.0
const TEAM_NAMES := ["العراق", "البرازيل", "الأرجنتين", "فرنسا", "ألمانيا", "اليابان", "السعودية", "المغرب", "إسبانيا", "إنكلترا"]
const TOURNEY_NAMES := ["كأس العالم", "كأس الخليج", "كأس العرب", "بطولة أوروبا"]
const TEAM_COSTS := [0, 0, 0, 0, 100, 120, 90, 110, 130, 130]

enum Screen { MENU, SELECT, GAME, RESULTS, SHOP }
var screen: Screen = Screen.MENU
var coins := 0
var wins := 0
var unlocked: Array = [0, 1, 2, 3]
var player_team := 0
var cpu_team := 1
var tournament := 0
var difficulty := 1
var score_player := 0
var score_cpu := 0
var time_left := 90.0
var puck := Vector2(360, 640)
var puck_vel := Vector2.ZERO
var player := Vector2(360, 930)
var cpu := Vector2(360, 350)
var player_radius := 39.0
var puck_radius := 18.0
var dragging := false
var active_touch := -1
var buttons: Array[Dictionary] = []
var message := ""
var music_on := true
var sfx_on := true
var music_player: AudioStreamPlayer

func _ready() -> void:
    _load_save()
    _setup_music()
    if music_on:
        music_player.play()
    queue_redraw()

func _process(delta: float) -> void:
    if screen == Screen.GAME:
        _update_game(delta)
    queue_redraw()

func _draw() -> void:
    buttons.clear()
    _draw_backdrop()
    match screen:
        Screen.MENU:
            _draw_menu()
        Screen.SELECT:
            _draw_select()
        Screen.GAME:
            _draw_match()
        Screen.RESULTS:
            _draw_results()
        Screen.SHOP:
            _draw_shop()

func _draw_backdrop() -> void:
    draw_rect(Rect2(0, 0, W, H), Color("#071827"))
    for i in range(26):
        var px := float((i * 113 + 31) % 720)
        var py := float((i * 197 + 53) % 1280)
        draw_circle(Vector2(px, py), 2.0, Color(0.25, 0.65, 0.8, 0.12))
    draw_rect(Rect2(18, 18, 684, 1244), Color(0.10, 0.28, 0.38, 0.22), false, 2.0, true)

func _txt(s: String, p: Vector2, size: int = 28, color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, width: float = 680) -> void:
    draw_string(ThemeDB.fallback_font, p, s, align, width, size, color)

func _button(rect: Rect2, label: String, action: String, color: Color = Color("#176b80")) -> void:
    buttons.append({"rect": rect, "action": action})
    draw_rect(rect, Color(0, 0, 0, 0.22), true, 16.0)
    draw_rect(Rect2(rect.position.x, rect.position.y - 3, rect.size.x, rect.size.y), color, true, 16.0)
    draw_rect(rect, color.lightened(0.20), false, 2.0, true)
    _txt(label, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.64), 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)

func _title(main: String, sub: String = "") -> void:
    _txt(main, Vector2(20, 100), 42, Color("#f5fbff"))
    if sub != "":
        _txt(sub, Vector2(20, 140), 19, Color("#9bb8c8"))

func _draw_menu() -> void:
    _title("WORLD HOCKEY", "NATIONS  •  لعبة هوكي المنتخبات")
    _draw_tournament_badge(360, 300, tournament)
    _txt("رصيد العملات: %d" % coins, Vector2(20, 430), 24, Color("#ffd166"))
    _txt("عدد الانتصارات: %d" % wins, Vector2(20, 466), 19, Color("#a9c6d5"))
    _button(Rect2(100, 535, 520, 82), "ابدأ مباراة", "select", Color("#087f68"))
    _button(Rect2(100, 645, 520, 72), "متجر المنتخبات", "shop", Color("#205f91"))
    _button(Rect2(100, 745, 250, 64), "الصعوبة: " + ["سهل", "متوسط", "صعب"][difficulty], "difficulty", Color("#62528d"))
    _button(Rect2(370, 745, 250, 64), "الموسيقى: " + ("تشغيل" if music_on else "إيقاف"), "music", Color("#37556a"))
    _button(Rect2(100, 830, 520, 64), "المؤثرات الصوتية: " + ("تشغيل" if sfx_on else "إيقاف"), "sfx", Color("#37556a"))
    _txt("العب بدون إنترنت • اربح العملات وافتح منتخبات جديدة", Vector2(20, 1010), 18, Color("#a9c6d5"))

func _draw_select() -> void:
    _title("اختيار المواجهة", "اختر منتخبك والخصم والبطولة")
    _txt("منتخب اللاعب", Vector2(20, 205), 25, Color("#ffd166"))
    _team_panel(player_team, Rect2(80, 230, 560, 155))
    _button(Rect2(90, 405, 245, 58), "السابق", "p_prev", Color("#315b78"))
    _button(Rect2(385, 405, 245, 58), "التالي", "p_next", Color("#315b78"))
    _txt("منتخب الخصم", Vector2(20, 510), 25, Color("#ff8ca0"))
    _team_panel(cpu_team, Rect2(80, 535, 560, 155))
    _button(Rect2(90, 710, 245, 58), "السابق", "c_prev", Color("#315b78"))
    _button(Rect2(385, 710, 245, 58), "التالي", "c_next", Color("#315b78"))
    _draw_tournament_badge(360, 870, tournament)
    _txt("البطولة: " + TOURNEY_NAMES[tournament], Vector2(20, 985), 25, Color("#ffd166"))
    _button(Rect2(90, 1020, 245, 62), "تغيير البطولة", "tourney", Color("#62528d"))
    _button(Rect2(385, 1020, 245, 62), "ابدأ اللعب", "play", Color("#087f68"))
    _button(Rect2(90, 1110, 540, 58), "رجوع للقائمة", "menu", Color("#37556a"))

func _team_panel(index: int, r: Rect2) -> void:
    draw_rect(r, Color("#102f43"), true, 18.0)
    _draw_flag(index, Rect2(r.position.x + 22, r.position.y + 35, 132, 84))
    _txt(TEAM_NAMES[index], Vector2(r.position.x + 175, r.position.y + 75), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 340)
    var status := "متاح" if unlocked.has(index) else "مقفل - %d عملة" % TEAM_COSTS[index]
    _txt(status, Vector2(r.position.x + 175, r.position.y + 112), 19, Color("#ffd166"), HORIZONTAL_ALIGNMENT_LEFT, 340)

func _draw_flag(index: int, r: Rect2) -> void:
    draw_rect(r, Color("#e9eef2"), true, 5.0)
    var h := r.size.y / 3.0
    match index:
        0: # Iraq
            draw_rect(Rect2(r.position.x, r.position.y, r.size.x, h), Color("#ce1126"))
            draw_rect(Rect2(r.position.x, r.position.y + h, r.size.x, h), Color.WHITE)
            draw_rect(Rect2(r.position.x, r.position.y + h * 2.0, r.size.x, h), Color("#007a3d"))
            _txt("الله أكبر", Vector2(r.position.x + 2, r.position.y + h * 2.0 - 2), 15, Color("#007a3d"))
        1: # Brazil
            draw_rect(r, Color("#009b3a"))
            var c := r.position + r.size * 0.5
            var pts := PackedVector2Array([c + Vector2(0, -31), c + Vector2(54, 0), c + Vector2(0, 31), c + Vector2(-54, 0)])
            draw_colored_polygon(pts, Color("#ffdf00"))
            draw_circle(c, 23, Color("#002776"))
        2: # Argentina
            draw_rect(Rect2(r.position.x, r.position.y, r.size.x, h), Color("#74acdf"))
            draw_rect(Rect2(r.position.x, r.position.y + h, r.size.x, h), Color.WHITE)
            draw_rect(Rect2(r.position.x, r.position.y + 2*h, r.size.x, h), Color("#74acdf"))
            draw_circle(r.position + r.size * 0.5, 11, Color("#f6b40e"))
        3: # France
            draw_rect(Rect2(r.position.x, r.position.y, r.size.x/3, r.size.y), Color("#002395"))
            draw_rect(Rect2(r.position.x + r.size.x/3, r.position.y, r.size.x/3, r.size.y), Color.WHITE)
            draw_rect(Rect2(r.position.x + 2*r.size.x/3, r.position.y, r.size.x/3, r.size.y), Color("#ed2939"))
        4: # Germany
            draw_rect(Rect2(r.position.x, r.position.y, r.size.x, h), Color.BLACK)
            draw_rect(Rect2(r.position.x, r.position.y+h, r.size.x, h), Color("#dd0000"))
            draw_rect(Rect2(r.position.x, r.position.y+2*h, r.size.x, h), Color("#ffce00"))
        5: # Japan
            draw_rect(r, Color.WHITE)
            draw_circle(r.position + r.size*0.5, 25, Color("#bc002d"))
        6: # Saudi Arabia
            draw_rect(r, Color("#006c35"))
            draw_rect(Rect2(r.position.x+15, r.position.y+42, r.size.x-30, 4), Color.WHITE)
            draw_rect(Rect2(r.position.x+42, r.position.y+55, r.size.x-84, 3), Color.WHITE)
        7: # Morocco
            draw_rect(r, Color("#c1272d"))
            var c2 := r.position + r.size*0.5
            for k in range(5):
                var a := -PI/2 + TAU * float(k)/5.0
                var b := -PI/2 + TAU * float((k+2)%5)/5.0
                draw_line(c2 + Vector2(cos(a),sin(a))*23, c2 + Vector2(cos(b),sin(b))*23, Color("#006233"), 3.0)
        8: # Spain
            draw_rect(Rect2(r.position.x, r.position.y, r.size.x, h*0.75), Color("#aa151b"))
            draw_rect(Rect2(r.position.x, r.position.y+h*0.75, r.size.x, h*1.5), Color("#f1bf00"))
            draw_rect(Rect2(r.position.x, r.position.y+h*2.25, r.size.x, h*0.75), Color("#aa151b"))
        9: # England
            draw_rect(r, Color.WHITE)
            draw_rect(Rect2(r.position.x+r.size.x*0.40, r.position.y, r.size.x*0.20, r.size.y), Color("#cf142b"))
            draw_rect(Rect2(r.position.x, r.position.y+r.size.y*0.38, r.size.x, r.size.y*0.24), Color("#cf142b"))
    draw_rect(r, Color("#ffffff"), false, 2.0, true)

func _draw_tournament_badge(cx: float, cy: float, idx: int) -> void:
    draw_circle(Vector2(cx, cy), 102, Color("#b78a35"))
    draw_circle(Vector2(cx, cy), 91, Color("#102c43"))
    draw_circle(Vector2(cx, cy), 73, Color("#1a5365"))
    if idx == 0:
        draw_colored_polygon(PackedVector2Array([Vector2(cx,cy-58),Vector2(cx+32,cy-8),Vector2(cx+18,cy+48),Vector2(cx-18,cy+48),Vector2(cx-32,cy-8)]), Color("#e8c66b"))
        draw_circle(Vector2(cx, cy-5), 15, Color("#f7e7ae"))
    elif idx == 1:
        for k in range(8):
            var a := TAU * float(k)/8.0
            draw_line(Vector2(cx,cy), Vector2(cx,cy)+Vector2(cos(a),sin(a))*58, Color("#d8bd75"), 5.0)
        draw_circle(Vector2(cx,cy), 20, Color("#f0d58b"))
    elif idx == 2:
        draw_circle(Vector2(cx,cy), 45, Color("#f2d16b"), false, 8.0)
        draw_arc(Vector2(cx,cy), 58, 0, TAU, 64, Color("#f2d16b"), 5.0)
    else:
        for k in range(5):
            var a := -PI/2 + TAU*float(k)/5.0
            var b := -PI/2 + TAU*float((k+2)%5)/5.0
            draw_line(Vector2(cx,cy)+Vector2(cos(a),sin(a))*54, Vector2(cx,cy)+Vector2(cos(b),sin(b))*54, Color("#f5d56e"), 7.0)
    _txt(["WORLD CUP","GULF CUP","ARAB CUP","EURO CUP"][idx], Vector2(cx-90, cy+128), 16, Color("#f5d56e"), HORIZONTAL_ALIGNMENT_CENTER, 180)

func _draw_match() -> void:
    # Vertical rink: opponent goal at the top, player goal at the bottom.
    draw_rect(Rect2(42, 170, 636, 930), Color("#dcecf1"), true, 34.0)
    draw_rect(Rect2(58, 186, 604, 898), Color("#087b91"), true, 28.0)
    draw_rect(Rect2(58, 186, 604, 898), Color("#b8e8ee"), false, 5.0, true)
    draw_line(Vector2(58, 635), Vector2(662, 635), Color(0.85,0.97,1,0.55), 4.0)
    draw_arc(Vector2(360, 635), 105, 0, TAU, 72, Color(0.85,0.97,1,0.5), 4.0)
    draw_rect(Rect2(235, 176, 250, 26), Color("#f4f8fa"), true, 8.0)
    draw_rect(Rect2(235, 1068, 250, 26), Color("#f4f8fa"), true, 8.0)
    draw_rect(Rect2(265, 180, 190, 12), Color("#ef476f"), true, 5.0)
    draw_rect(Rect2(265, 1078, 190, 12), Color("#ffca3a"), true, 5.0)
    _draw_flag(cpu_team, Rect2(70, 55, 88, 56))
    _draw_flag(player_team, Rect2(562, 55, 88, 56))
    _txt("%d" % score_cpu, Vector2(165, 100), 36, Color("#ff8ca0"), HORIZONTAL_ALIGNMENT_LEFT, 70)
    _txt("%d" % score_player, Vector2(480, 100), 36, Color("#ffd166"), HORIZONTAL_ALIGNMENT_RIGHT, 70)
    _txt("%02d" % int(ceil(time_left)), Vector2(275, 102), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 170)
    _draw_mallet(cpu, Color("#ef476f"))
    _draw_mallet(player, Color("#ffca3a"))
    draw_circle(puck + Vector2(0, 5), puck_radius + 4, Color(0,0,0,0.22))
    draw_circle(puck, puck_radius, Color("#182b3a"))
    draw_circle(puck + Vector2(-5,-5), 5, Color("#dcecf1"))
    _txt("اسحب القطعة الصفراء بإصبعك لتحريكها", Vector2(20, 1150), 19, Color("#c4dce7"))
    _button(Rect2(220, 1190, 280, 58), "إنهاء المباراة", "finish", Color("#8a4054"))

func _draw_mallet(pos: Vector2, col: Color) -> void:
    draw_circle(pos + Vector2(0,6), 43, Color(0,0,0,0.22))
    draw_circle(pos, 39, col)
    draw_circle(pos, 25, col.lightened(0.28))
    draw_circle(pos, 7, Color("#f7fbff"))

func _draw_results() -> void:
    _title("نهاية المباراة", "النتيجة النهائية")
    _draw_flag(player_team, Rect2(90, 280, 130, 82))
    _draw_flag(cpu_team, Rect2(500, 280, 130, 82))
    _txt("%d  -  %d" % [score_player, score_cpu], Vector2(190, 420), 64, Color("#ffd166"))
    _txt(TEAM_NAMES[player_team] + " ضد " + TEAM_NAMES[cpu_team], Vector2(20, 475), 24, Color.WHITE)
    _txt(message, Vector2(20, 555), 25, Color("#8ee0bd"))
    _button(Rect2(90, 680, 540, 72), "مباراة جديدة", "select", Color("#087f68"))
    _button(Rect2(90, 775, 540, 66), "القائمة الرئيسية", "menu", Color("#315b78"))

func _draw_shop() -> void:
    _title("متجر المنتخبات", "اربح المباريات حتى تفتح منتخبات جديدة")
    _txt("عملاتك: %d" % coins, Vector2(20, 175), 25, Color("#ffd166"))
    for i in range(4, TEAM_NAMES.size()):
        var yy := 225.0 + float(i-4)*135.0
        draw_rect(Rect2(65, yy, 590, 112), Color("#103247"), true, 16.0)
        _draw_flag(i, Rect2(85, yy+25, 105, 62))
        _txt(TEAM_NAMES[i], Vector2(215, yy+48), 25, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 180)
        var label := "مفتوح" if unlocked.has(i) else "فتح %d" % TEAM_COSTS[i]
        _button(Rect2(430, yy+30, 195, 52), label, "buy:%d" % i, Color("#98702d") if not unlocked.has(i) else Color("#287c5e"))
    _button(Rect2(90, 1120, 540, 62), "رجوع", "menu", Color("#315b78"))

func _draw_mallet_dummy() -> void:
    pass

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            _press(event.position, event.index)
        elif active_touch == event.index:
            dragging = false
            active_touch = -1
    elif event is InputEventScreenDrag:
        if dragging and (active_touch == -1 or active_touch == event.index):
            _move_player(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _press(event.position, -2)
        else:
            dragging = false
            active_touch = -1
    elif event is InputEventMouseMotion and dragging:
        _move_player(event.position)

func _press(pos: Vector2, touch_id: int) -> void:
    if screen == Screen.GAME:
        if Rect2(220, 1190, 280, 58).has_point(pos):
            _finish_game()
        elif pos.distance_to(player) < 100.0 and pos.y > 635:
            dragging = true
            active_touch = touch_id
            _move_player(pos)
        return
    for b in buttons:
        if (b["rect"] as Rect2).has_point(pos):
            _activate(String(b["action"]))
            return

func _move_player(pos: Vector2) -> void:
    # Player is confined to the lower half, away from the CPU's area.
    player = Vector2(clamp(pos.x, 105.0, 615.0), clamp(pos.y, 690.0, 1040.0))
    if player.distance_to(puck) < 78.0:
        var direction := (puck - player).normalized()
        if direction.length() < 0.1:
            direction = Vector2.UP
        puck = player + direction * 80.0
        puck_vel = direction * 520.0

func _activate(action: String) -> void:
    match action:
        "menu":
            screen = Screen.MENU
        "select":
            screen = Screen.SELECT
        "shop":
            screen = Screen.SHOP
        "difficulty":
            difficulty = (difficulty + 1) % 3
        "music":
            music_on = not music_on
            if music_on:
                music_player.play()
            else:
                music_player.stop()
        "sfx":
            sfx_on = not sfx_on
        "p_prev":
            player_team = _cycle_team(player_team, -1)
        "p_next":
            player_team = _cycle_team(player_team, 1)
        "c_prev":
            cpu_team = _cycle_team(cpu_team, -1)
        "c_next":
            cpu_team = _cycle_team(cpu_team, 1)
        "tourney":
            tournament = (tournament + 1) % TOURNEY_NAMES.size()
        "play":
            if player_team == cpu_team:
                cpu_team = (cpu_team + 1) % TEAM_NAMES.size()
            if not unlocked.has(player_team):
                screen = Screen.SHOP
            else:
                _start_match()
        "finish":
            _finish_game()
        _:
            if action.begins_with("buy:"):
                _buy_team(int(action.get_slice(":", 1)))
    _save()
    queue_redraw()

func _cycle_team(current: int, direction: int) -> int:
    var n := current
    for j in range(TEAM_NAMES.size()):
        n = posmod(n + direction, TEAM_NAMES.size())
        if unlocked.has(n):
            return n
    return current

func _buy_team(i: int) -> void:
    if i < 0 or i >= TEAM_NAMES.size() or unlocked.has(i):
        return
    if coins >= TEAM_COSTS[i]:
        coins -= TEAM_COSTS[i]
        unlocked.append(i)
        player_team = i
    _save()

func _start_match() -> void:
    score_player = 0
    score_cpu = 0
    time_left = 90.0
    puck = Vector2(360, 635)
    puck_vel = Vector2(0, 240)
    player = Vector2(360, 930)
    cpu = Vector2(360, 350)
    screen = Screen.GAME

func _update_game(delta: float) -> void:
    time_left -= delta
    if time_left <= 0.0:
        _finish_game()
        return

    # CPU stays in its half and never chases the puck into a corner.
    var speed := [220.0, 315.0, 410.0][difficulty]
    var target_x := clamp(puck.x, 165.0, 555.0)
    var target_y := clamp(puck.y - 115.0, 285.0, 535.0)
    if puck.y > 635.0:
        target_y = 440.0
        target_x = clamp(360.0 + (puck.x - 360.0) * 0.35, 200.0, 520.0)
    var target := Vector2(target_x, target_y)
    cpu = cpu.move_toward(target, speed * delta)
    cpu.x = clamp(cpu.x, 115.0, 605.0)
    cpu.y = clamp(cpu.y, 260.0, 555.0)

    if cpu.distance_to(puck) < 76.0:
        var hit := (puck - cpu).normalized()
        if hit.length() < 0.1:
            hit = Vector2.DOWN
        puck_vel = hit * (390.0 + difficulty * 95.0) + Vector2(randf_range(-65.0,65.0), 90.0)
        puck += hit * 78.0

    puck += puck_vel * delta
    puck_vel = puck_vel.move_toward(Vector2.ZERO, 68.0 * delta)

    if puck.x < 78.0:
        puck.x = 78.0
        puck_vel.x = abs(puck_vel.x)
    elif puck.x > 642.0:
        puck.x = 642.0
        puck_vel.x = -abs(puck_vel.x)

    if puck.y < 200.0:
        if puck.x > 235.0 and puck.x < 485.0:
            score_player += 1
            _goal_reset()
        else:
            puck.y = 200.0
            puck_vel.y = abs(puck_vel.y)
    elif puck.y > 1070.0:
        if puck.x > 235.0 and puck.x < 485.0:
            score_cpu += 1
            _goal_reset()
        else:
            puck.y = 1070.0
            puck_vel.y = -abs(puck_vel.y)

    if player.distance_to(puck) < 76.0:
        var pd := (puck - player).normalized()
        if pd.length() > 0.1:
            puck_vel = pd * 520.0
            puck += pd * 78.0

func _goal_reset() -> void:
    puck = Vector2(360, 635)
    puck_vel = Vector2(0, -190 if score_cpu > score_player else 190)
    cpu = Vector2(360, 350)
    player = Vector2(360, 930)

func _finish_game() -> void:
    if screen != Screen.GAME:
        return
    if score_player > score_cpu:
        wins += 1
        var reward := 35 + difficulty * 15
        coins += reward
        message = "فزت! حصلت على %d عملة" % reward
    elif score_player == score_cpu:
        coins += 10
        message = "تعادل! حصلت على 10 عملات"
    else:
        message = "حظاً أوفر، حاول مرة ثانية"
    screen = Screen.RESULTS
    _save()

func _setup_music() -> void:
    music_player = AudioStreamPlayer.new()
    add_child(music_player)
    var rate := 22050
    var seconds := 4
    var count := rate * seconds
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    for n in range(count):
        var t := float(n) / float(rate)
        var envelope := min(1.0, t * 5.0, (seconds - t) * 5.0)
        var wave := sin(TAU * 110.0 * t) * 0.035 + sin(TAU * 164.81 * t) * 0.018
        bytes.encode_s16(n * 2, int(clamp(wave * envelope, -1.0, 1.0) * 32767.0))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = rate
    wav.stereo = false
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
    wav.loop_begin = 0
    wav.loop_end = count
    wav.data = bytes
    music_player.stream = wav
    music_player.volume_db = -17.0

func _save() -> void:
    var data := {
        "coins": coins,
        "wins": wins,
        "unlocked": unlocked,
        "player_team": player_team,
        "cpu_team": cpu_team,
        "tournament": tournament,
        "difficulty": difficulty,
        "music_on": music_on,
        "sfx_on": sfx_on
    }
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(data))

func _load_save() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if not f:
        return
    var data = JSON.parse_string(f.get_as_text())
    if typeof(data) != TYPE_DICTIONARY:
        return
    coins = int(data.get("coins", 0))
    wins = int(data.get("wins", 0))
    unlocked = data.get("unlocked", [0,1,2,3])
    player_team = clampi(int(data.get("player_team", 0)), 0, TEAM_NAMES.size()-1)
    cpu_team = clampi(int(data.get("cpu_team", 1)), 0, TEAM_NAMES.size()-1)
    tournament = clampi(int(data.get("tournament", 0)), 0, TOURNEY_NAMES.size()-1)
    difficulty = clampi(int(data.get("difficulty", 1)), 0, 2)
    music_on = bool(data.get("music_on", true))
    sfx_on = bool(data.get("sfx_on", true))

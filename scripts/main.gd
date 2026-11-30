extends Node2D

const SAVE_PATH := "user://world_hockey_save.json"
const TEAM_NAMES := ["العراق", "البرازيل", "الأرجنتين", "فرنسا", "ألمانيا", "اليابان", "السعودية", "المغرب", "إسبانيا", "إنكلترا"]
const TOURNAMENTS := ["كأس العالم", "كأس الخليج", "كأس العرب", "كأس أوروبا"]
const TEAM_COLORS := [
    Color("#19a45b"), Color("#f4d03f"), Color("#75aadb"), Color("#3155a6"),
    Color("#e6e6e6"), Color("#d52b3f"), Color("#168c58"), Color("#c62828"),
    Color("#e63946"), Color("#e8e8e8")
]

enum Screen { MENU, SELECT, GAME, RESULTS, SHOP }
var screen: Screen = Screen.MENU
var coins := 0
var wins := 0
var unlocked_teams: Array = [0, 1, 2, 3]
var unlocked_tournaments: Array = [0]
var player_team := 0
var opponent_team := 1
var tournament := 0
var difficulty := 1 # 0 easy, 1 medium, 2 hard
var score_player := 0
var score_cpu := 0
var time_left := 90.0
var puck := Vector2(640, 360)
var puck_velocity := Vector2.ZERO
var player_mallet := Vector2(260, 360)
var cpu_mallet := Vector2(1020, 360)
var mallet_radius := 39.0
var puck_radius := 19.0
var dragging := false
var drag_pointer := -1
var game_message := ""
var music_on := true
var effects_on := true
var ui_buttons: Array[Dictionary] = []
var last_goal_side := 0

func _ready() -> void:
    _load_save()
    set_process(true)
    set_process_input(true)

func _process(delta: float) -> void:
    if screen == Screen.GAME:
        _update_game(delta)
    queue_redraw()

func _draw() -> void:
    _draw_background()
    match screen:
        Screen.MENU:
            _draw_menu()
        Screen.SELECT:
            _draw_selection()
        Screen.GAME:
            _draw_game()
        Screen.RESULTS:
            _draw_results()
        Screen.SHOP:
            _draw_shop()

func _draw_background() -> void:
    draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#081b2b"))
    for i in range(18):
        var x := float((i * 137) % 1280)
        var y := float((i * 83) % 720)
        draw_circle(Vector2(x, y), 2.0, Color(0.25, 0.55, 0.7, 0.18))

func _draw_title(title: String, subtitle: String = "") -> void:
    _text(title, Vector2(0, 88), 48, Color("#f5f7fa"), HORIZONTAL_ALIGNMENT_CENTER, 1280)
    if subtitle != "":
        _text(subtitle, Vector2(0, 126), 19, Color("#9eb8c9"), HORIZONTAL_ALIGNMENT_CENTER, 1280)

func _draw_menu() -> void:
    _draw_title("WORLD HOCKEY NATIONS", "بطولة العالم لهوكي الطاولة")
    _text("🪙  %d" % coins, Vector2(1010, 55), 25, Color("#ffd166"), HORIZONTAL_ALIGNMENT_LEFT, 220)
    _button(Rect2(440, 205, 400, 76), "ابدأ اللعب", "select", Color("#13a878"))
    _button(Rect2(440, 305, 400, 76), "المتجر", "shop", Color("#236a9b"))
    _button(Rect2(440, 405, 400, 76), "تغيير الصعوبة: " + ["سهل", "متوسط", "صعب"][difficulty], "difficulty", Color("#5b568f"))
    _button(Rect2(440, 505, 190, 60), "الموسيقى: " + ("ON" if music_on else "OFF"), "music", Color("#33495c"))
    _button(Rect2(650, 505, 190, 60), "الصوت: " + ("ON" if effects_on else "OFF"), "effects", Color("#33495c"))
    _text("فوزك يمنحك عملات لفتح المنتخبات والبطولات", Vector2(0, 640), 20, Color("#b8cbd8"), HORIZONTAL_ALIGNMENT_CENTER, 1280)

func _draw_selection() -> void:
    _draw_title("اختيار المباراة", "اختر منتخبك والخصم والبطولة")
    _text("منتخبك", Vector2(0, 190), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 640)
    _text("الخصم", Vector2(640, 190), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 640)
    _draw_team_card(player_team, Rect2(120, 220, 430, 150), true)
    _draw_team_card(opponent_team, Rect2(730, 220, 430, 150), false)
    _button(Rect2(120, 395, 190, 54), "السابق", "player_prev", Color("#315b78"))
    _button(Rect2(360, 395, 190, 54), "التالي", "player_next", Color("#315b78"))
    _button(Rect2(730, 395, 190, 54), "السابق", "cpu_prev", Color("#315b78"))
    _button(Rect2(970, 395, 190, 54), "التالي", "cpu_next", Color("#315b78"))
    _text("البطولة: " + TOURNAMENTS[tournament], Vector2(0, 495), 26, Color("#ffd166"), HORIZONTAL_ALIGNMENT_CENTER, 1280)
    _button(Rect2(410, 530, 210, 58), "تغيير البطولة", "tournament", Color("#67528e"))
    _button(Rect2(650, 530, 210, 58), "العب الآن", "play", Color("#13a878"))
    _button(Rect2(40, 40, 150, 52), "رجوع", "menu", Color("#33495c"))

func _draw_team_card(index: int, rect: Rect2, is_player: bool) -> void:
    var color: Color = TEAM_COLORS[index % TEAM_COLORS.size()]
    draw_rect(rect, Color("#112f45"), true, 14.0)
    draw_circle(rect.position + Vector2(85, 75), 48, color)
    draw_circle(rect.position + Vector2(85, 75), 39, Color("#f5f5f5"))
    draw_circle(rect.position + Vector2(85, 75), 29, color)
    var status := "مفتوح" if unlocked_teams.has(index) else "🔒 %d عملة" % _team_price(index)
    _text(TEAM_NAMES[index], rect.position + Vector2(155, 72), 30, Color.WHITE)
    _text(status, rect.position + Vector2(155, 112), 19, Color("#ffd166") if not unlocked_teams.has(index) else Color("#83d6b0"))

func _draw_game() -> void:
    draw_rect(Rect2(70, 70, 1140, 580), Color("#0b5470"), true, 28.0)
    draw_rect(Rect2(90, 90, 1100, 540), Color("#117b91"), true, 20.0)
    draw_rect(Rect2(640, 90, 3, 540), Color(0.85, 0.96, 1.0, 0.55))
    draw_arc(Vector2(640, 360), 105, 0, TAU, 80, Color(0.85, 0.96, 1.0, 0.45), 3.0)
    draw_rect(Rect2(70, 280, 30, 160), Color("#e9f4f7"), true, 8.0)
    draw_rect(Rect2(1180, 280, 30, 160), Color("#e9f4f7"), true, 8.0)
    draw_rect(Rect2(90, 90, 1100, 540), Color("#c8edf4"), false, 5.0)
    _draw_mallet(player_mallet, Color("#ffca3a"))
    _draw_mallet(cpu_mallet, Color("#ef476f"))
    draw_circle(puck, puck_radius + 4, Color("#d8f3f7"))
    draw_circle(puck, puck_radius, Color("#263746"))
    _text("%s  %d" % [TEAM_NAMES[player_team], score_player], Vector2(110, 55), 27, Color.WHITE)
    _text("%d  %s" % [score_cpu, TEAM_NAMES[opponent_team]], Vector2(850, 55), 27, Color.WHITE)
    _text("%02d" % int(ceil(time_left)), Vector2(600, 55), 29, Color("#ffd166"), HORIZONTAL_ALIGNMENT_CENTER, 80)
    _text("اسحب القرص الأصفر بإصبعك أو بالماوس", Vector2(0, 680), 18, Color("#c7dce7"), HORIZONTAL_ALIGNMENT_CENTER, 1280)
    _button(Rect2(1090, 12, 150, 44), "إنهاء المباراة", "finish", Color("#7c394a"))

func _draw_mallet(pos: Vector2, color: Color) -> void:
    draw_circle(pos + Vector2(0, 5), mallet_radius + 3, Color(0, 0, 0, 0.22))
    draw_circle(pos, mallet_radius, color)
    draw_circle(pos, mallet_radius * 0.62, color.lightened(0.28))
    draw_circle(pos, mallet_radius * 0.18, Color("#f8fbff"))

func _draw_results() -> void:
    _draw_title("انتهت المباراة", "النتيجة النهائية")
    _text("%s   %d  -  %d   %s" % [TEAM_NAMES[player_team], score_player, score_cpu, TEAM_NAMES[opponent_team]], Vector2(0, 245), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1280)
    _text(game_message, Vector2(0, 320), 27, Color("#ffd166"), HORIZONTAL_ALIGNMENT_CENTER, 1280)
    _button(Rect2(440, 405, 400, 70), "العب مرة ثانية", "select", Color("#13a878"))
    _button(Rect2(440, 495, 400, 65), "القائمة الرئيسية", "menu", Color("#315b78"))

func _draw_shop() -> void:
    _draw_title("المتجر", "افتح منتخبات جديدة بالعملات")
    _text("رصيدك: %d 🪙" % coins, Vector2(0, 155), 27, Color("#ffd166"), HORIZONTAL_ALIGNMENT_CENTER, 1280)
    for i in range(4, TEAM_NAMES.size()):
        var col := (i - 4) % 3
        var row := int((i - 4) / 3)
        var rect := Rect2(180 + col * 315, 205 + row * 145, 280, 115)
        draw_rect(rect, Color("#12364b"), true, 12.0)
        draw_circle(rect.position + Vector2(52, 56), 30, TEAM_COLORS[i])
        _text(TEAM_NAMES[i], rect.position + Vector2(100, 48), 23, Color.WHITE)
        var label := "مفتوح" if unlocked_teams.has(i) else "فتح - %d 🪙" % _team_price(i)
        _button(Rect2(rect.position.x + 95, rect.position.y + 60, 155, 42), label, "buy:%d" % i, Color("#b17b2e") if not unlocked_teams.has(i) else Color("#277b5c"))
    _button(Rect2(40, 40, 150, 52), "رجوع", "menu", Color("#33495c"))

func _button(rect: Rect2, label: String, action: String, color: Color) -> void:
    ui_buttons.append({"rect": rect, "action": action})
    draw_rect(rect, color, true, 13.0)
    draw_rect(rect, color.lightened(0.18), false, 2.0, true)
    _text(label, rect.position + Vector2(0, rect.size.y * 0.64), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)

func _text(value: String, pos: Vector2, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = 600) -> void:
    draw_string(ThemeDB.fallback_font, pos, value, align, width, size, color)

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            _handle_press(event.position, event.index)
        else:
            if drag_pointer == event.index:
                dragging = false
                drag_pointer = -1
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _handle_press(event.position, -2)
        else:
            dragging = false
            drag_pointer = -1
    elif event is InputEventScreenDrag:
        if dragging and (drag_pointer == -1 or drag_pointer == event.index):
            _move_player_mallet(event.position)
    elif event is InputEventMouseMotion:
        if dragging:
            _move_player_mallet(event.position)

func _handle_press(pos: Vector2, pointer: int) -> void:
    if screen == Screen.GAME:
        if Rect2(1090, 12, 150, 44).has_point(pos):
            _finish_game()
            return
        if pos.x < 640 and pos.distance_to(player_mallet) < 100:
            dragging = true
            drag_pointer = pointer
            _move_player_mallet(pos)
        return
    ui_buttons.clear()
    queue_redraw()
    # Buttons are registered during draw; rebuild once if needed.
    if ui_buttons.is_empty():
        _draw()
    for item in ui_buttons:
        if item.rect.has_point(pos):
            _activate(item.action)
            return

func _move_player_mallet(pos: Vector2) -> void:
    player_mallet = Vector2(clamp(pos.x, 110.0, 620.0), clamp(pos.y, 110.0, 610.0))
    if player_mallet.distance_to(puck) < mallet_radius + puck_radius:
        var dir := (puck - player_mallet).normalized()
        if dir == Vector2.ZERO:
            dir = Vector2.RIGHT
        puck = player_mallet + dir * (mallet_radius + puck_radius + 2)
        puck_velocity = dir * 520.0 + Vector2(0, -30)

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
        "effects":
            effects_on = not effects_on
        "player_prev":
            player_team = _cycle_team(player_team, -1)
        "player_next":
            player_team = _cycle_team(player_team, 1)
        "cpu_prev":
            opponent_team = _cycle_team(opponent_team, -1)
        "cpu_next":
            opponent_team = _cycle_team(opponent_team, 1)
        "tournament":
            tournament = (tournament + 1) % TOURNAMENTS.size()
            if not unlocked_tournaments.has(tournament):
                tournament = 0
        "play":
            if player_team == opponent_team:
                opponent_team = (opponent_team + 1) % TEAM_NAMES.size()
            if unlocked_teams.has(player_team) and unlocked_teams.has(opponent_team):
                _start_game()
            else:
                screen = Screen.SHOP
        "finish":
            _finish_game()
        _:
            if action.begins_with("buy:"):
                _buy_team(int(action.get_slice(":", 1)))
    _save()
    queue_redraw()

func _cycle_team(current: int, direction: int) -> int:
    var next := current
    for _i in range(TEAM_NAMES.size()):
        next = posmod(next + direction, TEAM_NAMES.size())
        if unlocked_teams.has(next):
            return next
    return current

func _team_price(index: int) -> int:
    return 80 + (index - 4) * 35

func _buy_team(index: int) -> void:
    if unlocked_teams.has(index):
        return
    var price := _team_price(index)
    if coins >= price:
        coins -= price
        unlocked_teams.append(index)
        player_team = index
    _save()

func _start_game() -> void:
    score_player = 0
    score_cpu = 0
    time_left = 90.0
    puck = Vector2(640, 360)
    puck_velocity = Vector2.ZERO
    player_mallet = Vector2(260, 360)
    cpu_mallet = Vector2(1020, 360)
    screen = Screen.GAME

func _update_game(delta: float) -> void:
    time_left -= delta
    if time_left <= 0:
        _finish_game()
        return
    var cpu_speed: float = [260.0, 360.0, 470.0][difficulty]
    var target := Vector2(1010, clamp(puck.y, 125.0, 595.0))
    if puck.x > 640:
        target.x = min(1080.0, puck.x + 120.0)
    cpu_mallet = cpu_mallet.move_toward(target, cpu_speed * delta)
    if cpu_mallet.distance_to(puck) < mallet_radius + puck_radius:
        var dir := (puck - cpu_mallet).normalized()
        if dir == Vector2.ZERO:
            dir = Vector2.LEFT
        puck_velocity = dir * (430.0 + difficulty * 90.0) + Vector2(-80, randf_range(-100, 100))
        puck = cpu_mallet + dir * (mallet_radius + puck_radius + 2)
    puck += puck_velocity * delta
    puck_velocity = puck_velocity.move_toward(Vector2.ZERO, 55.0 * delta)
    if puck.y < 110 + puck_radius:
        puck.y = 110 + puck_radius
        puck_velocity.y = abs(puck_velocity.y)
    elif puck.y > 610 - puck_radius:
        puck.y = 610 - puck_radius
        puck_velocity.y = -abs(puck_velocity.y)
    if puck.x < 100:
        if puck.y > 280 and puck.y < 440:
            score_cpu += 1
            _reset_after_goal(-1)
        else:
            puck.x = 100 + puck_radius
            puck_velocity.x = abs(puck_velocity.x)
    elif puck.x > 1180:
        if puck.y > 280 and puck.y < 440:
            score_player += 1
            _reset_after_goal(1)
        else:
            puck.x = 1180 - puck_radius
            puck_velocity.x = -abs(puck_velocity.x)

func _reset_after_goal(side: int) -> void:
    last_goal_side = side
    puck = Vector2(640, 360)
    puck_velocity = Vector2.ZERO
    player_mallet = Vector2(260, 360)
    cpu_mallet = Vector2(1020, 360)

func _finish_game() -> void:
    if screen != Screen.GAME:
        return
    if score_player > score_cpu:
        wins += 1
        var reward := 35 + difficulty * 15
        coins += reward
        game_message = "فزت! حصلت على %d عملة" % reward
    elif score_player == score_cpu:
        coins += 10
        game_message = "تعادل! حصلت على 10 عملات"
    else:
        game_message = "حظاً أوفر في المباراة القادمة"
    screen = Screen.RESULTS
    _save()

func _save() -> void:
    var data := {
        "coins": coins,
        "wins": wins,
        "unlocked_teams": unlocked_teams,
        "unlocked_tournaments": unlocked_tournaments,
        "difficulty": difficulty,
        "music_on": music_on,
        "effects_on": effects_on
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
    var parsed = JSON.parse_string(f.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    coins = int(parsed.get("coins", 0))
    wins = int(parsed.get("wins", 0))
    unlocked_teams = parsed.get("unlocked_teams", [0, 1, 2, 3])
    unlocked_tournaments = parsed.get("unlocked_tournaments", [0])
    difficulty = int(parsed.get("difficulty", 1))
    music_on = bool(parsed.get("music_on", true))
    effects_on = bool(parsed.get("effects_on", true))
